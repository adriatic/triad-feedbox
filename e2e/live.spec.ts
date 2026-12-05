// LU1: live updates, against LOCAL Supabase (Lumen seed). An owner's open
// board, Messages page and header count show a member's new idea, vote,
// vote taken back, comment and message within 10 seconds, without a reload,
// keeping what the owner typed and the scroll position. The tab asks nothing
// while hidden and asks at once when shown. Failed requests show one quiet
// line after several in a row. Anyone who is not an owner is refused by
// GET /api/changes. The browser still never calls Supabase (fixtures.ts).
// LU2: a change made after the page is drawn and before its first answer
// shows at that answer; the tests wait for the answer of the page they opened.
import type { Browser, BrowserContext, Frame, Request } from "@playwright/test";
import { CHANGES_PATH, CHANGES_REFUSALS } from "../lib/live/words";
import { LIVE_PAUSED_TEXT } from "../lib/live/poller";
import { admin, boardId, people, signIn, userId, viewerState } from "./helpers";
import { expect, test, type Page } from "./fixtures";

const who = people("live");
const RUN = `${Date.now()}`;
// A word no other idea has, so the owner's search finds only the new idea.
const WORD = `quokka${RUN}`;
const IDEA = `${WORD[0]!.toUpperCase()}${WORD.slice(1)} shows up live`;
const COMMENT = `E2E live comment ${RUN}`;
const MESSAGE = `E2E live message ${RUN}`;
const SEEDED = "Search inside attachments";
/** Within 10 seconds of the member's action (the task's limit; the page asks every 5). */
const LIVE = { timeout: 10_000 };

let ownerEmail = "";
let memberEmail = "";

test.beforeAll(async ({ browser, baseURL }) => {
  ownerEmail = who.email("owner");
  memberEmail = who.email("member");
  for (const [email, name] of [[ownerEmail, "E2E Live Owner"], [memberEmail, "E2E Live Member"]] as const) {
    const context = await browser.newContext({ baseURL });
    await signIn(await context.newPage(), baseURL!, email, name);
    await context.close();
  }
  await admin.from("board_owners").insert({ board_id: await boardId(), user_id: await userId(ownerEmail) }).throwOnError();
});

test.afterAll(async () => {
  await who.cleanUp();
});

async function as(browser: Browser, baseURL: string, email: string | null, viewport = { width: 1280, height: 800 }): Promise<{ context: BrowserContext; page: Page }> {
  const context = await browser.newContext({ baseURL, viewport });
  const page = await context.newPage();
  if (email) await signIn(page, baseURL, email, null);
  return { context, page };
}

const isChanges = (r: Request) => new URL(r.url()).pathname === CHANGES_PATH;
/**
 * Open a page (goto, or a sign-in that ends on it) and wait until THAT page has
 * asked for the marker and got it (task LU2). An answer to a request the page
 * before it sent does not count: each request is tagged with the number of
 * main-frame navigations seen when it was sent, and only requests sent after
 * the first navigation of open() count. (Before LU2 any answer counted, so a
 * test could hide the tab before the new page had asked at all.)
 */
async function openAndWaitForMarker(page: Page, open: () => Promise<unknown>) {
  let navigations = 0;
  const sentAfter = new WeakMap<Request, number>();
  const onNavigated = (frame: Frame) => {
    if (frame === page.mainFrame()) navigations += 1;
  };
  const onRequest = (r: Request) => {
    if (isChanges(r)) sentAfter.set(r, navigations);
  };
  page.on("framenavigated", onNavigated);
  page.on("request", onRequest);
  try {
    const answered = page.waitForResponse((r) => isChanges(r.request()) && r.ok() && (sentAfter.get(r.request()) ?? 0) > 0);
    await open();
    await answered;
  } finally {
    page.off("framenavigated", onNavigated);
    page.off("request", onRequest);
  }
}
const row = (page: Page, title: string) => page.getByTestId("idea-row").filter({ hasText: title });
const messagesLink = (page: Page) => page.locator("header.site-header").getByTestId("messages-link");
const scrollY = (page: Page) => page.evaluate(() => Math.round(window.scrollY));

/** Make the tab look hidden or visible to the page, as switching tabs does. */
async function setVisible(page: Page, visible: boolean) {
  await page.evaluate((v) => {
    Object.defineProperty(document, "visibilityState", { configurable: true, get: () => (v ? "visible" : "hidden") });
    Object.defineProperty(document, "hidden", { configurable: true, get: () => !v });
    document.dispatchEvent(new Event("visibilitychange"));
  }, visible);
}

test("only an owner gets the change marker; a visitor and a member are refused in words (task LU1)", async ({ browser, baseURL, request }) => {
  const visitor = await request.get(CHANGES_PATH);
  expect(visitor.status()).toBe(401);
  expect(await visitor.json()).toEqual({ error: CHANGES_REFUSALS.visitor });

  const member = await as(browser, baseURL!, memberEmail);
  const refused = await member.page.request.get(CHANGES_PATH);
  expect(refused.status()).toBe(403);
  expect(await refused.json()).toEqual({ error: CHANGES_REFUSALS.notOwner });
  expect(refused.headers()["cache-control"]).toContain("no-store");
  await member.context.close();

  const owner = await as(browser, baseURL!, ownerEmail);
  const answer = await owner.page.request.get(CHANGES_PATH);
  expect(answer.status()).toBe(200);
  const body = await answer.json();
  // Only the marker, no content.
  expect(Object.keys(body)).toEqual(["marker"]);
  expect(body.marker).toMatch(/^[0-9a-f]{64}$/);
  // Asked again with nothing changed: the same marker.
  expect((await (await owner.page.request.get(CHANGES_PATH)).json()).marker).toBe(body.marker);
  await owner.context.close();
});

test("members and visitors do not ask for changes (task LU1)", async ({ browser, baseURL, page }) => {
  const asked: string[] = [];
  page.on("request", (r) => isChanges(r) && asked.push(r.url()));
  await page.goto("/");
  const member = await as(browser, baseURL!, memberEmail);
  member.page.on("request", (r) => isChanges(r) && asked.push(r.url()));
  await member.page.goto("/");
  await member.page.waitForTimeout(6_000);
  expect(asked).toEqual([]);
  await member.context.close();
});

test("the owner's open board shows a member's vote, idea, vote taken back and comment within 10 seconds, keeping scroll and search text (task LU1)", async ({ browser, baseURL }) => {
  // A short window, so the board can be scrolled.
  const owner = await as(browser, baseURL!, null, { width: 1280, height: 480 });
  await openAndWaitForMarker(owner.page, () => signIn(owner.page, baseURL!, ownerEmail, null));
  await expect(viewerState(owner.page)).toHaveText("Signed in as owner");
  const member = await as(browser, baseURL!, memberEmail);

  // 1. A vote on an idea already on the board, while the owner is scrolled down.
  const before = Number(await row(owner.page, SEEDED).getByTestId("vote-count").textContent());
  await owner.page.evaluate(() => window.scrollTo(0, 150));
  const y = await scrollY(owner.page);
  expect(y).toBeGreaterThan(0);
  await member.page.goto("/");
  await row(member.page, SEEDED).getByRole("button", { name: new RegExp(`^Vote, .*: ${SEEDED}$`) }).click();
  await expect(row(member.page, SEEDED).getByRole("button", { name: /^Remove your vote/ })).toBeVisible();
  await expect(row(owner.page, SEEDED).getByTestId("vote-count")).toHaveText(String(before + 1), LIVE);
  expect(await scrollY(owner.page)).toBe(y);

  // 2. The owner searches for a word; the member posts an idea with it. The search box keeps the text.
  const search = owner.page.getByRole("searchbox", { name: "Search ideas" });
  await search.fill(WORD);
  await expect(owner.page).toHaveURL(new RegExp(`q=${WORD}`));
  await expect(owner.page.getByText("No ideas match your search.")).toBeVisible();
  await member.page.goto("/ideas/new");
  await member.page.getByLabel("Title").fill(IDEA);
  await member.page.getByRole("button", { name: "Post idea" }).click();
  await expect(member.page).toHaveURL(/\/ideas\/\d+$/);
  await expect(row(owner.page, IDEA)).toBeVisible(LIVE);
  await expect(row(owner.page, IDEA).getByTestId("vote-count")).toHaveText("1");
  await expect(search).toHaveValue(WORD);

  // 3. The member takes back their vote (a removal): the owner's count goes down.
  await member.page.getByRole("button", { name: new RegExp(`^Remove your vote, 1 vote: ${IDEA}$`) }).click();
  await expect(member.page.getByRole("button", { name: new RegExp(`^Vote, 0 votes: ${IDEA}$`) })).toBeVisible();
  await expect(row(owner.page, IDEA).getByTestId("vote-count")).toHaveText("0", LIVE);

  // 4. A comment: the owner's row shows it.
  await member.page.getByLabel("Add a comment").fill(COMMENT);
  await member.page.getByRole("button", { name: "Post comment" }).click();
  await expect(member.page.getByText(COMMENT)).toBeVisible();
  await expect(row(owner.page, IDEA)).toContainText("1 comment", LIVE);
  await expect(search).toHaveValue(WORD);
  await expect(owner.page.getByTestId("live-paused")).toHaveCount(0);

  await member.context.close();
  await owner.context.close();
});

test("a member's message shows on the owner's open Messages page and in the header count within 10 seconds (task LU1)", async ({ browser, baseURL }) => {
  const board = await as(browser, baseURL!, ownerEmail);
  const inbox = await as(browser, baseURL!, ownerEmail);
  await Promise.all([
    openAndWaitForMarker(board.page, () => board.page.goto("/")),
    openAndWaitForMarker(inbox.page, () => inbox.page.goto("/messages")),
  ]);
  const label = (await messagesLink(board.page).textContent()) ?? "";
  const unread = Number(/\((\d+)\)/.exec(label)?.[1] ?? "0");

  const member = await as(browser, baseURL!, memberEmail);
  await member.page.goto("/contact");
  await member.page.getByLabel("Your message").fill(MESSAGE);
  await member.page.getByRole("button", { name: "Send message" }).click();
  await expect(member.page.locator("form.contact-form").getByRole("status")).toHaveText("Your message was sent to the owner.");

  await expect(messagesLink(board.page)).toHaveText(`Messages (${unread + 1})`, LIVE);
  await expect(inbox.page.getByTestId("message").first()).toContainText(MESSAGE, LIVE);
  await expect(inbox.page.getByTestId("message").filter({ hasText: MESSAGE }).getByText("New", { exact: true })).toBeVisible();

  // Marked read on Messages: the other tab's header count follows.
  await inbox.page.getByTestId("message").filter({ hasText: MESSAGE }).getByRole("button", { name: "Mark as read" }).click();
  await expect(messagesLink(board.page)).toHaveText(unread > 0 ? `Messages (${unread})` : "Messages", LIVE);

  await member.context.close();
  await board.context.close();
  await inbox.context.close();
});

test("a hidden tab asks nothing; shown again it asks at once and shows what changed (task LU1)", async ({ browser, baseURL }) => {
  const owner = await as(browser, baseURL!, ownerEmail);
  await openAndWaitForMarker(owner.page, () => owner.page.goto("/"));
  const times: number[] = [];
  owner.page.on("request", (r) => isChanges(r) && times.push(Date.now()));

  await setVisible(owner.page, false);
  const hiddenAt = Date.now();
  // While hidden, a member votes: nothing is asked, so nothing changes on the owner's page.
  const before = Number(await row(owner.page, "Share a note by link").getByTestId("vote-count").textContent());
  const member = await as(browser, baseURL!, memberEmail);
  await member.page.goto("/");
  await row(member.page, "Share a note by link").getByRole("button", { name: /^Vote, / }).click();
  await expect(row(member.page, "Share a note by link").getByRole("button", { name: /^Remove your vote/ })).toBeVisible();
  await owner.page.waitForTimeout(12_000);
  expect(times.filter((t) => t > hiddenAt + 500)).toEqual([]);
  await expect(row(owner.page, "Share a note by link").getByTestId("vote-count")).toHaveText(String(before));

  // Shown again: a request at once (well before 5 seconds), and the vote shows.
  const shownAt = Date.now();
  const next = owner.page.waitForRequest(isChanges);
  await setVisible(owner.page, true);
  await next;
  expect(Date.now() - shownAt).toBeLessThan(2_000);
  await expect(row(owner.page, "Share a note by link").getByTestId("vote-count")).toHaveText(String(before + 1), LIVE);

  await member.context.close();
  await owner.context.close();
});

test("a change made after the page is drawn and before its first answer shows at that answer (task LU2)", async ({ browser, baseURL }) => {
  const TITLE = "Tag notes by colour";
  const owner = await as(browser, baseURL!, ownerEmail);
  // Leave the board for a page that does not ask, so every request held below is the new board page's.
  await owner.page.goto("/changelog");
  // Hold the page's requests for the marker until the member has voted.
  let release: () => void = () => {};
  const gate = new Promise<void>((r) => (release = r));
  let held = 0;
  let firstHeld: () => void = () => {};
  const asked = new Promise<void>((r) => (firstHeld = r));
  await owner.context.route(`**${CHANGES_PATH}`, async (route) => {
    held += 1;
    firstHeld();
    await gate;
    await route.continue();
  });
  await owner.page.goto("/");
  // The board is drawn and has sent its first request, which waits here.
  await asked;
  const before = Number(await row(owner.page, TITLE).getByTestId("vote-count").textContent());

  // The member votes now: after the owner's page was drawn, before its first answer.
  const member = await as(browser, baseURL!, memberEmail);
  await member.page.goto("/");
  await row(member.page, TITLE).getByRole("button", { name: /^Vote, / }).click();
  await expect(row(member.page, TITLE).getByRole("button", { name: /^Remove your vote/ })).toBeVisible();
  expect(held).toBe(1);
  await expect(row(owner.page, TITLE).getByTestId("vote-count")).toHaveText(String(before));

  // The first answer goes out now and already holds the vote: the page shows it,
  // without waiting for a later change (before task LU2 it was only remembered).
  const answered = owner.page.waitForResponse((r) => isChanges(r.request()) && r.ok());
  release();
  await answered;
  await expect(row(owner.page, TITLE).getByTestId("vote-count")).toHaveText(String(before + 1), LIVE);

  await member.context.close();
  await owner.context.close();
});

test("one failed request shows nothing; several in a row show one quiet line, gone when they work again (task LU1)", async ({ browser, baseURL }) => {
  const owner = await as(browser, baseURL!, ownerEmail);
  await openAndWaitForMarker(owner.page, () => owner.page.goto("/"));
  let failed = 0;
  await owner.context.route(`**${CHANGES_PATH}`, (route) => {
    failed += 1;
    return route.abort();
  });
  await expect.poll(() => failed, { timeout: 7_000 }).toBe(1);
  await expect(owner.page.getByTestId("live-paused")).toHaveCount(0);
  await expect(owner.page.getByRole("alert").filter({ hasText: /\S/ })).toHaveCount(0);
  await expect(owner.page.getByTestId("live-paused")).toHaveText(LIVE_PAUSED_TEXT, { timeout: 15_000 });
  await expect(owner.page.getByTestId("live-paused")).toHaveCount(1);
  await owner.context.unroute(`**${CHANGES_PATH}`);
  await expect(owner.page.getByTestId("live-paused")).toHaveCount(0, LIVE);
  await owner.context.close();
});
