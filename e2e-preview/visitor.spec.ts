// P1a: what a visitor sees on the hosted Preview of a pull request (task P1,
// section 4): the board, the tabs, search, one idea and the changelog. Reads
// only: no sign-in, no vote, no comment. The Preview's data (board "lumen" on
// feedbox-preview) has been changed by hand since the seed, so nothing here
// expects a count or an order from supabase/seed.sql.
//
// Runs in two places:
// - .github/workflows/preview-visitor.yml, against the Preview
//   (playwright.preview.config.ts, PREVIEW_URL);
// - the e2e job of CI, against the local app with the Lumen seed (project
//   "preview-visitor-local" in playwright.config.ts), to prove the checks
//   before they ever reach a Preview.
//
// The bypass secret (VERCEL_AUTOMATION_BYPASS_SECRET) is sent as the header
// x-vercel-protection-bypass, and only on requests to the Preview's own
// origin. It is never put in an address, and nothing here prints it.
import { expect, test, type Page } from "@playwright/test";

export const SIGN_IN_MESSAGE = "Preview is behind Vercel's sign-in: the bypass secret is missing or revoked";

// Vercel adds its toolbar (vercel.live) to Preview pages. It is blocked, as
// is every other site, but asking for it is not a failure.
const VERCEL_TOOLBAR = /^https:\/\/vercel\.live$/;

const rows = (page: Page) => page.getByTestId("idea-row");
const titles = (page: Page) => rows(page).locator(".idea-title");
const tabs = (page: Page) => page.getByRole("navigation", { name: "Ideas by status" }).locator(".tab");
const TAB_NAMES = ["Open", "Planned", "Building", "Shipped"] as const;

let origin = "";
let signIn = false;
let otherSites: string[] = [];
let consoleErrors: string[] = [];

test.beforeEach(async ({ context, page, baseURL }) => {
  if (!baseURL) throw new Error("No baseURL: set PREVIEW_URL");
  origin = new URL(baseURL).origin;
  signIn = false;
  otherSites = [];
  consoleErrors = [];
  const secret = process.env.VERCEL_AUTOMATION_BYPASS_SECRET ?? "";

  await context.route("**/*", (route) => {
    const request = route.request();
    const url = new URL(request.url());
    if (url.origin !== origin) {
      if (request.isNavigationRequest() && /(^|\.)vercel\.com$/.test(url.hostname)) signIn = true;
      else if (!VERCEL_TOOLBAR.test(url.origin)) otherSites.push(url.origin);
      return route.abort();
    }
    if (!secret) return route.continue();
    return route.continue({ headers: { ...request.headers(), "x-vercel-protection-bypass": secret } });
  });

  page.on("console", (message) => {
    if (message.type() !== "error") return;
    const where = message.location().url;
    // A blocked request to another site logs "Failed to load resource" there;
    // that is reported by the other-sites check, not here.
    if (where && !where.startsWith(origin)) return;
    consoleErrors.push(message.text());
  });
});

test.afterEach(() => {
  // Behind the sign-in nothing else is worth reporting: open() already said why.
  if (signIn) return;
  expect([...new Set(otherSites)], "requests from the browser to other sites").toEqual([]);
  expect(consoleErrors, "errors in the browser console").toEqual([]);
});

/** Opens a page of the app; fails with one plain sentence when Vercel's sign-in is in the way. */
async function open(page: Page, path: string) {
  let status = 0;
  try {
    status = (await page.goto(path))?.status() ?? 0;
  } catch (error) {
    if (signIn) throw new Error(SIGN_IN_MESSAGE);
    throw error;
  }
  // The browser follows Vercel's 302 by itself (a redirect never reaches the
  // route handler), so the sign-in page is seen by where the page ended up.
  if (new URL(page.url()).origin !== origin || (await page.title()).includes("Vercel")) signIn = true;
  if (signIn) throw new Error(SIGN_IN_MESSAGE);
  expect(status, `HTTP status of ${path}`).toBe(200);
}

/** The number in a tab, for example 4 in "Open 4". */
async function tabCount(page: Page, name: string): Promise<number> {
  const text = (await tabs(page).filter({ hasText: new RegExp(`^${name} \\d+$`) }).textContent()) ?? "";
  return Number(text.replace(/\D/g, ""));
}

/** Rows shown, checked against the tab's number: the rows, or the empty text when it is 0. */
async function expectRowsMatch(page: Page, name: string) {
  const n = await tabCount(page, name);
  if (n === 0) await expect(page.getByText(`No ${name} ideas yet.`)).toBeVisible();
  else await expect(rows(page)).toHaveCount(n);
}

test("board", async ({ page }) => {
  await open(page, "/");
  await expect(page.getByRole("heading", { level: 1, name: "What should Lumen do next?" })).toBeVisible();
  await expect(page.getByTestId("viewer-state")).toHaveText("Viewing as visitor");
  for (const name of TAB_NAMES) await expect(tabs(page).filter({ hasText: new RegExp(`^${name} \\d+$`) })).toHaveCount(1);
  await expect(tabs(page).first()).toHaveText(/^Open \d+$/);
  await expect(tabs(page).first()).toHaveAttribute("aria-current", "page");
  await expectRowsMatch(page, "Open");
});

test("tabs", async ({ page }) => {
  await open(page, "/");
  for (const name of TAB_NAMES.slice(1)) {
    await tabs(page).filter({ hasText: new RegExp(`^${name} \\d+$`) }).click();
    await expect(page).toHaveURL(new RegExp(`/\\?tab=${name.toLowerCase()}$`));
    const current = tabs(page).filter({ hasText: new RegExp(`^${name} \\d+$`) });
    await expect(current).toHaveAttribute("aria-current", "page");
    await expectRowsMatch(page, name);
  }
});

test("search", async ({ page }) => {
  await open(page, "/");
  const first = (await titles(page).first().textContent())?.trim();
  test.skip(!first, "The Open tab has no idea to search for.");
  const search = page.getByRole("searchbox", { name: "Search ideas" });
  // The whole title: word_similarity of a title with itself is 1, so it is always found.
  await search.fill(first!);
  await expect(page).toHaveURL(/\/\?q=/);
  await expect(titles(page).filter({ hasText: first! })).not.toHaveCount(0);
  await search.fill("qqqqqqzzzz");
  await expect(page).toHaveURL(/\/\?q=qqqqqqzzzz$/);
  await expect(page.getByText("No ideas match your search.")).toBeVisible();
});

test("one idea", async ({ page }) => {
  await open(page, "/");
  const first = titles(page).first();
  const title = (await first.textContent())?.trim();
  test.skip(!title, "The Open tab has no idea to open.");
  await first.click();
  await expect(page).toHaveURL(/\/ideas\/\d+$/);
  await expect(page.getByRole("heading", { level: 1, name: title! })).toBeVisible();
  await expect(page.getByRole("region", { name: "Comments" }).getByRole("heading", { level: 2 })).toHaveText(/^(No comments|\d+ comments?)$/);
  await expect(page.getByRole("link", { name: "Sign in to comment" })).toBeVisible();
  await expect(page.getByRole("textbox", { name: "Add a comment" })).toHaveCount(0);
});

test("changelog", async ({ page }) => {
  await open(page, "/changelog");
  await expect(page.getByRole("heading", { level: 1, name: "What shipped in Lumen" })).toBeVisible();
  const releases = page.getByTestId("release");
  await expect(releases.first()).toBeVisible();
  const link = releases.first().locator(".release-link").first();
  await link.click();
  await expect(page).toHaveURL(/\/ideas\/\d+$/);
  await expect(page.getByRole("heading", { level: 1 })).toBeVisible();
});
