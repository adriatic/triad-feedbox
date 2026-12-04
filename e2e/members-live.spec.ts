// MW1b: Nik's hand check MW1 ("the owner watches three members", steps
// MW1-18 to MW1-27, 2026-12-02) repeated by a test, against LOCAL Supabase
// (Lumen seed), with four browser contexts: the owner and three members who
// sign in through the real sign-in flow (Fred already named; Bea and Cal name
// themselves on "Welcome to Lumen"). The members' boards keep their default
// sort (Most votes); the owner's board is sorted Newest. The owner's board,
// header count and Messages page are never reloaded; every change shows there
// within 10 seconds, and the database holds every action exactly once.
//
// Then variants aimed at the two clicks that never reached Supabase in MW1
// (Cal's first vote at MW1-19, Cal's message at MW1-25): a vote clicked at
// once after typing in the search box, and while the list is drawn again; a
// message sent at once after /contact opens, and right after another action
// in the same window. Some runs slow down the app's page requests, as a
// hosted Preview is slower than the Mac. For each attempt the test records
// whether a server action left the browser, what the server answered,
// whether the database stored it, and what the person saw. Every attempt
// must be stored exactly once or show an error in words: a silent loss fails.
//
// Task MW1c fixed the three silent losses MW1b found: V6 (a vote clicked
// before the page has started) is now stored once; V8 (a vote waiting behind
// a request with no answer) and M5 (a message whose request has no answer)
// now say so in words after the time limit, and a later answer still counts.
//
// Each attempt's line is printed with the prefix "MW1B " (the task's report
// reads them from the test output). The browser still never calls Supabase
// (fixtures.ts).
import type { Browser, BrowserContext, Request, Route } from "@playwright/test";
import { ANSWER_TIME_LIMIT_MS, VOTE_NOT_REACHED } from "../lib/feedbox";
import { CHANGES_PATH } from "../lib/live/words";
import { MESSAGE_WORDS } from "../lib/messages/core";
import { admin, boardId, people, sb, signIn, signInLink, userId, viewerState } from "./helpers";
import { expect, test, type Page } from "./fixtures";

const who = people("mw1b");
const RUN = `${Date.now()}`;
/** Within 10 seconds of a member's action (the task's limit; the owner's page asks every 5). */
const LIVE = { timeout: 10_000 };
/** How long an attempt may take to settle before it counts as lost. */
const SETTLE = 15_000;

let ownerEmail = "";
let fredEmail = "";
let lumen = "";

test.beforeAll(async ({ browser, baseURL }) => {
  ownerEmail = who.email("owner");
  fredEmail = who.email("fred");
  for (const [email, name] of [[ownerEmail, "E2E MW1b Owner"], [fredEmail, "Fred J."]] as const) {
    const context = await browser.newContext({ baseURL });
    await signIn(await context.newPage(), baseURL!, email, name);
    await context.close();
  }
  lumen = await boardId();
  await admin.from("board_owners").insert({ board_id: lumen, user_id: await userId(ownerEmail) }).throwOnError();
});

test.afterAll(async () => {
  await who.cleanUp();
  expect(straightToSupabase, "requests from the browser straight to Supabase").toEqual([]);
});

/* ---------- what each window sends ---------- */

/**
 * A server action call: a POST from the page with the Next-Action header; or,
 * before the page's scripts have started, the browser's own form POST (a
 * page load), which Next.js also runs as the server action.
 */
const isAction = (r: Request) => r.method() === "POST" && (r.headers()["next-action"] !== undefined || r.isNavigationRequest());
const isChanges = (r: Request) => new URL(r.url()).pathname === CHANGES_PATH;
/** A page request of the app's router (a soft navigation or a refresh). */
const isRsc = (r: Request) => r.method() === "GET" && new URL(r.url()).searchParams.has("_rsc");

interface Sent {
  at: number;
  form: boolean;
  status: number | null;
  failed: string | null;
}

/** Every server action the page sends, with the answer's status (null while none came). */
function watchActions(page: Page): Sent[] {
  const sent: Sent[] = [];
  page.on("request", (r) => {
    if (!isAction(r)) return;
    const s: Sent = { at: Date.now(), form: r.isNavigationRequest(), status: null, failed: null };
    sent.push(s);
    r.response().then((res) => (s.status = res?.status() ?? null), () => undefined);
  });
  page.on("requestfailed", (r) => {
    if (!isAction(r)) return;
    const s = sent.find((x) => x.status === null && x.failed === null);
    if (s) s.failed = r.failure()?.errorText ?? "failed";
  });
  return sent;
}

/** Slow down the app's page requests (soft navigations), as on a hosted Preview. */
async function slowPages(context: BrowserContext, ms: number) {
  await context.route(
    (url) => url.searchParams.has("_rsc"),
    async (route: Route) => {
      await new Promise((r) => setTimeout(r, ms));
      await route.continue().catch(() => undefined);
    },
  );
}

/**
 * Slow down the page's scripts, so the page shows before it has started
 * (before React hydrates it): a slow or cold hosted Preview, a slow network.
 */
async function slowScripts(context: BrowserContext, ms: number) {
  await context.route(
    (url) => url.pathname.startsWith("/_next/static/chunks/"),
    async (route: Route) => {
      await new Promise((r) => setTimeout(r, ms));
      await route.continue().catch(() => undefined);
    },
  );
}

interface Slow {
  pages?: number;
  scripts?: number;
}

async function slowDown(context: BrowserContext, slow: Slow) {
  if (slow.pages) await slowPages(context, slow.pages);
  if (slow.scripts) await slowScripts(context, slow.scripts);
}

/** One row of the report. */
interface Line {
  step: string;
  who: string;
  what: string;
  reached: string;
  stored: string;
  saw: string;
  owner: string;
}

function print(kind: string, row: object) {
  console.log(`MW1B ${kind} ${JSON.stringify(row)}`);
}

/* ---------- people and pages ---------- */

/** Requests from any of this file's windows straight to Supabase (there must be none, as in fixtures.ts). */
const straightToSupabase: string[] = [];

async function context(browser: Browser, baseURL: string): Promise<{ context: BrowserContext; page: Page }> {
  const ctx = await browser.newContext({ baseURL });
  await ctx.route(`${sb.apiUrl}/**`, (route) => {
    straightToSupabase.push(route.request().url());
    return route.abort();
  });
  return { context: ctx, page: await ctx.newPage() };
}

/** A new person signs in for the first time and names themselves on "Welcome to Lumen". */
async function signUpNamed(page: Page, baseURL: string, email: string, name: string) {
  const { href } = await signInLink(email, baseURL, "/");
  await page.goto(href);
  await page.getByRole("button", { name: "Finish signing in" }).click();
  await expect(page).toHaveURL(/\/welcome\?next=/);
  await expect(page.getByRole("heading", { level: 1 })).toHaveText("Welcome to Lumen");
  await page.getByLabel("Name shown with your ideas").fill(name);
  await page.getByRole("button", { name: "Continue" }).click();
  await expect(viewerState(page)).toHaveText(`Signed in as ${name}`);
}

const row = (page: Page, title: string) => page.getByTestId("idea-row").filter({ hasText: title });
const voteButton = (page: Page, title: string) => row(page, title).getByRole("button", { name: new RegExp(`: ${escape(title)}$`) });
const messagesLink = (page: Page) => page.locator("header.site-header").getByTestId("messages-link");
const contactForm = (page: Page) => page.locator("form.contact-form");
const search = (page: Page) => page.getByRole("searchbox", { name: "Search ideas" });

function escape(s: string): string {
  return s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

function unreadIn(label: string | null): number {
  return Number(/\((\d+)\)/.exec(label ?? "")?.[1] ?? "0");
}

async function votesOf(idea: number, user?: string): Promise<number> {
  let q = admin.from("votes").select("idea_id", { count: "exact", head: true }).eq("idea_id", idea);
  if (user) q = q.eq("user_id", user);
  const { count } = await q.throwOnError();
  return count ?? 0;
}

async function storedCount(idea: number): Promise<number> {
  const { data } = await admin.from("ideas").select("vote_count").eq("id", idea).single().throwOnError();
  return data.vote_count as number;
}

async function messagesWith(body: string): Promise<number> {
  const { count } = await admin.from("messages").select("id", { count: "exact", head: true }).eq("body", body).throwOnError();
  return count ?? 0;
}

async function commentsWith(body: string): Promise<number> {
  const { count } = await admin.from("comments").select("id", { count: "exact", head: true }).eq("body", body).throwOnError();
  return count ?? 0;
}

/** Wait until the vote button is settled (not busy) and say what it shows, with any error under it. */
async function voteSeen(page: Page, title: string): Promise<string> {
  const button = voteButton(page, title);
  await expect(button).toHaveAttribute("aria-busy", "false", { timeout: SETTLE }).catch(() => undefined);
  const label = (await button.getAttribute("aria-label").catch(() => null)) ?? "(no button)";
  const busy = (await button.getAttribute("aria-busy").catch(() => null)) === "true";
  const alert = await row(page, title).getByRole("alert").textContent({ timeout: 500 }).catch(() => null);
  return `${label.replace(`: ${title}`, "")}${busy ? " (still busy)" : ""}${alert ? `; error: ${alert}` : ""}`;
}

/** What the Contact form shows after Send: the sent line, an error, or nothing. */
async function messageSeen(page: Page): Promise<string> {
  const form = contactForm(page);
  const status = form.getByRole("status");
  const alert = form.getByRole("alert");
  await expect(status.or(alert)).toBeVisible({ timeout: SETTLE }).catch(() => undefined);
  if (await status.isVisible()) return (await status.textContent()) ?? "";
  if (await alert.isVisible()) return `error: ${await alert.textContent()}`;
  const left = await form.locator("textarea").inputValue().catch(() => "(no box)");
  const greyed = await form.getByRole("button", { name: "Send message" }).isDisabled().catch(() => false);
  return `nothing shown${greyed ? ", Send greyed out" : ""} (the box holds ${left === "" ? "nothing" : `"${left.slice(0, 40)}"`})`;
}

/* ---------- 1. MW1-18 to MW1-27, repeated ---------- */

test("MW1 repeated: the owner watches three members; every action shows live and is stored once (task MW1b)", async ({ browser, baseURL }) => {
  test.setTimeout(240_000);
  const base = baseURL!;
  const WORD = `wombat${RUN}`;
  const IDEA = `${WORD[0]!.toUpperCase()}${WORD.slice(1)} idea from Bea`;
  const COMMENT_FRED = `MW1b comment from Fred ${RUN}`;
  const COMMENT_BEA = `MW1b comment from Bea ${RUN}`;
  const MESSAGE_BEA = `MW1b message from Bea ${RUN}`;
  const MESSAGE_CAL = `MW1b message from Cal ${RUN}`;
  const beaEmail = who.email("bea");
  const calEmail = who.email("cal");
  const lines: Line[] = [];
  const t0 = Date.now();
  const clock = () => `${((Date.now() - t0) / 1000).toFixed(1)} s`;

  // The owner: the board sorted Newest, and Messages in a second tab of the same session.
  const owner = await context(browser, base);
  await signIn(owner.page, base, ownerEmail, null);
  await expect(viewerState(owner.page)).toHaveText("Signed in as owner");
  const inbox = await owner.context.newPage();
  const boardAsked = owner.page.waitForResponse((r) => isChanges(r.request()) && r.ok());
  const inboxAsked = inbox.waitForResponse((r) => isChanges(r.request()) && r.ok());
  await owner.page.goto("/?sort=new");
  await inbox.goto("/messages");
  await Promise.all([boardAsked, inboxAsked]);
  // From here on neither owner tab may load a page again.
  let ownerLoads = 0;
  owner.page.on("load", () => (ownerLoads += 1));
  inbox.on("load", () => (ownerLoads += 1));
  const unread0 = unreadIn(await messagesLink(owner.page).textContent());

  // The members: Fred already named; Bea and Cal name themselves.
  const fred = await context(browser, base);
  await signIn(fred.page, base, fredEmail, null);
  const bea = await context(browser, base);
  await signUpNamed(bea.page, base, beaEmail, "Bea K.");
  const cal = await context(browser, base);
  await signUpNamed(cal.page, base, calEmail, "Cal T.");
  const sent = { fred: watchActions(fred.page), bea: watchActions(bea.page), cal: watchActions(cal.page) };
  const [fredId, beaId, calId] = await Promise.all([userId(fredEmail), userId(beaEmail), userId(calEmail)]);

  /** How long until the owner's page shows it. */
  async function ownerSees(check: () => Promise<void>): Promise<string> {
    const start = Date.now();
    await check();
    return `${((Date.now() - start) / 1000).toFixed(1)} s after the member's screen settled`;
  }

  // MW1-18: Bea posts an idea. Her own vote comes with it.
  await bea.page.goto("/ideas/new");
  const beaBefore = sent.bea.length;
  await bea.page.getByLabel("Title").fill(IDEA);
  await bea.page.getByRole("button", { name: "Post idea" }).click();
  await expect(bea.page).toHaveURL(/\/ideas\/\d+$/);
  const idea = Number(/\/ideas\/(\d+)$/.exec(bea.page.url())![1]);
  let seen = await ownerSees(() => expect(row(owner.page, IDEA).getByTestId("vote-count")).toHaveText("1", LIVE));
  // The first row of the owner's board sorted Newest.
  await expect(owner.page.getByTestId("idea-row").first()).toContainText(IDEA);
  lines.push({ step: "MW1-18", who: "Bea", what: "posts the idea", reached: `${sent.bea.length - beaBefore} server actions`, stored: `1 idea; ${await votesOf(idea, beaId)} vote by Bea`, saw: "the idea's page", owner: `the idea, first, with 1 vote, ${seen}` });

  // MW1-19: Cal, on his board (default sort, Most votes), types a search and clicks the idea's vote button as soon as the list shows it.
  await cal.page.goto("/");
  await expect(cal.page).toHaveURL(/\/$/);
  const calBefore = sent.cal.length;
  await search(cal.page).pressSequentially(`${WORD} idea`, { delay: 60 });
  await voteButton(cal.page, IDEA).click();
  let calSaw = await voteSeen(cal.page, IDEA);
  seen = await ownerSees(() => expect(row(owner.page, IDEA).getByTestId("vote-count")).toHaveText("2", LIVE));
  lines.push({ step: "MW1-19", who: "Cal", what: "searches and votes at once", reached: actionsText(sent.cal.slice(calBefore)), stored: `${await votesOf(idea, calId)} vote by Cal`, saw: calSaw, owner: `2 votes, ${seen}` });
  expect(await votesOf(idea, calId)).toBe(1);

  // MW1-20: Fred votes from his board.
  await fred.page.goto("/");
  const fredBefore = sent.fred.length;
  await voteButton(fred.page, IDEA).click();
  const fredSaw = await voteSeen(fred.page, IDEA);
  seen = await ownerSees(() => expect(row(owner.page, IDEA).getByTestId("vote-count")).toHaveText("3", LIVE));
  lines.push({ step: "MW1-20", who: "Fred", what: "votes", reached: actionsText(sent.fred.slice(fredBefore)), stored: `${await votesOf(idea, fredId)} vote by Fred`, saw: fredSaw, owner: `3 votes, ${seen}` });
  expect(await votesOf(idea, fredId)).toBe(1);

  // MW1-21: Cal clicks again to take his vote back.
  const calBefore2 = sent.cal.length;
  await voteButton(cal.page, IDEA).click();
  calSaw = await voteSeen(cal.page, IDEA);
  seen = await ownerSees(() => expect(row(owner.page, IDEA).getByTestId("vote-count")).toHaveText("2", LIVE));
  lines.push({ step: "MW1-21", who: "Cal", what: "takes his vote back", reached: actionsText(sent.cal.slice(calBefore2)), stored: `${await votesOf(idea, calId)} vote by Cal (taken back)`, saw: calSaw, owner: `2 votes, ${seen}` });
  expect(await votesOf(idea, calId)).toBe(0);

  // MW1-22 and MW1-23: two comments, by Fred and by Bea.
  for (const [name, m, body, n] of [["Fred", fred, COMMENT_FRED, 1], ["Bea", bea, COMMENT_BEA, 2]] as const) {
    await m.page.goto(`/ideas/${idea}`);
    const before = sent[name === "Fred" ? "fred" : "bea"].length;
    await m.page.getByLabel("Add a comment").fill(body);
    await m.page.getByRole("button", { name: "Post comment" }).click();
    await expect(m.page.getByText(body)).toBeVisible();
    seen = await ownerSees(() => expect(row(owner.page, IDEA)).toContainText(n === 1 ? "1 comment" : "2 comments", LIVE));
    lines.push({ step: n === 1 ? "MW1-22" : "MW1-23", who: name, what: "comments", reached: actionsText(sent[name === "Fred" ? "fred" : "bea"].slice(before)), stored: `${await commentsWith(body)} comment`, saw: "the comment under the idea", owner: `"${n === 1 ? "1 comment" : "2 comments"}" on the row, ${seen}` });
    expect(await commentsWith(body)).toBe(1);
  }

  // MW1-24 and MW1-25: two messages through Contact the owner. Cal goes there from his board by the footer link, right after his vote.
  await bea.page.locator("footer.site-footer").getByRole("link", { name: "Contact the owner" }).click();
  await expect(bea.page).toHaveURL(/\/contact$/);
  const beaMsgBefore = sent.bea.length;
  await contactForm(bea.page).getByLabel("Your message").fill(MESSAGE_BEA);
  await contactForm(bea.page).getByRole("button", { name: "Send message" }).click();
  const beaSaw = await messageSeen(bea.page);
  seen = await ownerSees(async () => {
    await expect(messagesLink(owner.page)).toHaveText(`Messages (${unread0 + 1})`, LIVE);
    await expect(inbox.getByTestId("message").first()).toContainText(MESSAGE_BEA, LIVE);
  });
  lines.push({ step: "MW1-24", who: "Bea", what: "sends a message", reached: actionsText(sent.bea.slice(beaMsgBefore)), stored: `${await messagesWith(MESSAGE_BEA)} message`, saw: beaSaw, owner: `header Messages (${unread0 + 1}), first on Messages, ${seen}` });
  expect(await messagesWith(MESSAGE_BEA)).toBe(1);

  await cal.page.locator("footer.site-footer").getByRole("link", { name: "Contact the owner" }).click();
  await expect(cal.page).toHaveURL(/\/contact$/);
  const calMsgBefore = sent.cal.length;
  await contactForm(cal.page).getByLabel("Your message").fill(MESSAGE_CAL);
  await contactForm(cal.page).getByRole("button", { name: "Send message" }).click();
  const calMsgSaw = await messageSeen(cal.page);
  seen = await ownerSees(async () => {
    await expect(messagesLink(owner.page)).toHaveText(`Messages (${unread0 + 2})`, LIVE);
    await expect(inbox.getByTestId("message").first()).toContainText(MESSAGE_CAL, LIVE);
  });
  lines.push({ step: "MW1-25", who: "Cal", what: "sends a message", reached: actionsText(sent.cal.slice(calMsgBefore)), stored: `${await messagesWith(MESSAGE_CAL)} message`, saw: calMsgSaw, owner: `header Messages (${unread0 + 2}), first on Messages, ${seen}` });
  expect(await messagesWith(MESSAGE_CAL)).toBe(1);

  // MW1-26 and MW1-27: the owner's Messages page lists both, newest first, both new; the board shows 2 votes and 2 comments.
  await expect(inbox.getByTestId("message").nth(0)).toContainText(MESSAGE_CAL);
  await expect(inbox.getByTestId("message").nth(1)).toContainText(MESSAGE_BEA);
  for (const body of [MESSAGE_CAL, MESSAGE_BEA]) {
    await expect(inbox.getByTestId("message").filter({ hasText: body }).getByText("New", { exact: true })).toBeVisible();
  }
  await expect(row(owner.page, IDEA).getByTestId("vote-count")).toHaveText("2");
  await expect(row(owner.page, IDEA)).toContainText("2 comments");
  lines.push({ step: "MW1-26/27", who: "owner", what: "reads the board and Messages", reached: "no reload", stored: "-", saw: "-", owner: `2 votes and 2 comments on the row; Messages lists Cal's, then Bea's, both New; ${ownerLoads} page loads` });

  // The database: every action exactly once.
  expect(await votesOf(idea)).toBe(2);
  expect(await storedCount(idea)).toBe(2);
  expect(await votesOf(idea, beaId)).toBe(1);
  // The owner's tabs were never loaded again.
  expect(ownerLoads).toBe(0);
  for (const l of lines) print("step", l);
  print("timing", { total: clock() });

  for (const c of [fred, bea, cal, owner]) await c.context.close();
});

function actionsText(sent: Sent[]): string {
  if (sent.length === 0) return "NO server action sent";
  return sent
    .map((s) => `${s.form ? "form post" : "action"} ${s.failed ? `failed: ${s.failed}` : `answered ${s.status ?? "nothing"}`}`)
    .join(", ");
}

/* ---------- 2. variants aimed at the lost clicks ---------- */

interface Attempt {
  variant: string;
  n: number;
  sent: number;
  status: string;
  stored: number;
  saw: string;
  lost: boolean;
}

function summarize(variant: string, attempts: Attempt[]) {
  for (const a of attempts) print("attempt", a);
  const sentOk = attempts.filter((a) => a.sent > 0).length;
  const storedOnce = attempts.filter((a) => a.stored === 1).length;
  const lost = attempts.filter((a) => a.lost);
  print("variant", { variant, attempts: attempts.length, reachedServer: sentOk, storedOnce, lostSilently: lost.length, errorShown: attempts.filter((a) => a.saw.includes("error:")).length });
  return lost;
}

/** Ideas made by an admin for the vote variants: one per attempt, so each click is a vote, not a take-back. */
async function makeIdeas(prefix: string, n: number, author: string): Promise<{ id: number; title: string }[]> {
  const rows = Array.from({ length: n }, (_, i) => ({ board_id: lumen, author_id: author, title: `${prefix} idea ${i + 1}` }));
  const { data } = await admin.from("ideas").insert(rows).select("id, title").throwOnError();
  // The author's own vote comes with each idea; take it away so every count starts at 0.
  await admin.from("votes").delete().in("idea_id", data.map((d) => d.id)).throwOnError();
  return (data as { id: number; title: string }[]).sort((a, b) => a.id - b.id);
}

type VoteVariant = {
  name: string;
  slow: Slow;
  click: "after-typing" | "during-redraw" | "as-soon-as-shown" | "before-start" | "after-load" | "behind-stalled";
  tries?: number;
};

const VOTE_VARIANTS: VoteVariant[] = [
  { name: "V1 vote at once after the last keystroke (no wait)", slow: {}, click: "after-typing" },
  { name: "V2 vote while the list is drawn again (page request on its way)", slow: {}, click: "during-redraw" },
  { name: "V3 as V1, page requests slowed by 1.5 s", slow: { pages: 1500 }, click: "after-typing" },
  { name: "V4 as V2, page requests slowed by 1.5 s", slow: { pages: 1500 }, click: "during-redraw" },
  { name: "V5 Nik's way: type, vote as soon as the list shows the idea, page requests slowed by 1.5 s", slow: { pages: 1500 }, click: "as-soon-as-shown" },
  // V6 (MW1c): the click lands before React has started the page; the browser posts the vote form itself.
  { name: "V6 vote with the mouse as soon as the board shows, before its scripts have started (scripts slowed by 1.5 s)", slow: { scripts: 1500 }, click: "before-start" },
  { name: "V7 as V6, but voting after the page has finished loading", slow: { scripts: 1500 }, click: "after-load" },
  // V8 (MW1c): a vote waits behind an earlier request that has no answer; after the time limit it says so in words.
  { name: "V8 vote while an earlier vote's request in the same window has no answer (a stalled connection)", slow: {}, click: "behind-stalled", tries: 5 },
];
const VOTE_TRIES = 15;

for (const v of VOTE_VARIANTS) {
  const tries = v.tries ?? VOTE_TRIES;
  test(`lost clicks: ${v.name}, ${tries} times (task MW1b)`, async ({ browser, baseURL }) => {
    test.setTimeout(tries * 40_000);
    const voterEmail = who.email(`voter-${v.name.slice(0, 2).toLowerCase()}`);
    const voter = await context(browser, baseURL!);
    await signIn(voter.page, baseURL!, voterEmail, `Voter ${v.name.slice(0, 2)}`);
    const voterId = await userId(voterEmail);
    const word = `numbat${v.name.slice(1, 2)}x${RUN}`;
    const ideas = await makeIdeas(`${word[0]!.toUpperCase()}${word.slice(1)}`, v.click === "behind-stalled" ? 2 * tries : tries, await userId(ownerEmail));
    await slowDown(voter.context, v.slow);
    const sent = watchActions(voter.page);
    const attempts: Attempt[] = [];

    for (let i = 0; i < tries; i++) {
      const target = ideas[i]!;
      const tail = ` idea ${i + 1}`;
      if (v.click === "behind-stalled") {
        // Two ideas on the board; the first vote's request never gets an answer, then the person votes for the second.
        const first = ideas[tries + i]!;
        await voter.page.goto(`/?q=${encodeURIComponent(word)}`);
        await voter.page.waitForLoadState("load");
        let held: Route | null = null;
        await voter.page.route(
          (url) => url.pathname === "/",
          async (route) => {
            if (route.request().method() === "POST" && held === null) {
              held = route; // no answer, until released below
              return;
            }
            await route.continue().catch(() => undefined);
          },
        );
        await voteButton(voter.page, first.title).click();
        const before = sent.length;
        const clicked = Date.now();
        await voteButton(voter.page, target.title).click();
        const saw = await voteSeen(voter.page, target.title);
        const waited = Date.now() - clicked;
        const stored = await votesOf(target.id, voterId);
        const mine = sent.slice(before);
        // MW1c: words, and the count as the database last said (0, not counted), since the vote was not sent.
        expect(saw).toBe(`Vote, 0 votes; error: ${VOTE_NOT_REACHED}`);
        expect(mine.length).toBe(0);
        expect(stored).toBe(0);
        expect(waited).toBeGreaterThanOrEqual(ANSWER_TIME_LIMIT_MS - 500);
        // The connection comes back: the earlier request is answered, the waiting vote is sent, and its late answer sets the button.
        await held!.continue().catch(() => undefined);
        await expect(voteButton(voter.page, target.title)).toHaveAttribute("aria-label", `Remove your vote, 1 vote: ${target.title}`, { timeout: SETTLE });
        await expect(row(voter.page, target.title).getByRole("alert")).toHaveCount(0);
        const later = await votesOf(target.id, voterId);
        expect(later).toBe(1);
        attempts.push({
          variant: v.name.slice(0, 2),
          n: i + 1,
          sent: mine.length,
          status: actionsText(mine),
          stored,
          saw: `${saw} (after ${(waited / 1000).toFixed(1)} s); once the earlier request was answered: ${await voteSeen(voter.page, target.title)}, stored ${later}`,
          lost: stored !== 1 && !saw.includes("error:"),
        });
        await voter.page.unrouteAll({ behavior: "ignoreErrors" });
        continue;
      }
      if (v.click === "before-start" || v.click === "after-load") {
        // The board opens already searched (as after pressing Enter in the search box); the vote follows.
        const before = sent.length;
        await voter.page.goto(`/?q=${encodeURIComponent(`${word}${tail}`)}`, { waitUntil: v.click === "after-load" ? "load" : "commit" });
        if (v.click === "before-start") {
          // A person's click as soon as the button shows: the mouse, without Playwright's waiting.
          const button = voteButton(voter.page, target.title);
          await button.waitFor();
          // The search lists up to 15 of these ideas; bring this one into the window first (MW1c: without this, MW1b clicked beside some buttons).
          // (The browser's own scroll, at once: Playwright's would wait, and the page would have started by then.)
          await button.evaluate((el) => el.scrollIntoView({ block: "center" }));
          const box = (await button.boundingBox())!;
          await voter.page.mouse.click(box.x + box.width / 2, box.y + box.height / 2);
          // MW1c: the browser posts the vote form and comes back to the same page, at the idea's row.
          await voter.page.waitForURL((url) => url.hash === `#idea-${target.id}`, { timeout: SETTLE });
        } else {
          await voteButton(voter.page, target.title).click();
        }
        const saw = await voteSeen(voter.page, target.title);
        const stored = await votesOf(target.id, voterId);
        const mine = sent.slice(before);
        if (v.click === "before-start") {
          // The same page (the board, still searched), showing the true count.
          const url = new URL(voter.page.url());
          expect(url.pathname).toBe("/");
          expect(url.searchParams.get("q")).toBe(`${word}${tail}`);
          expect(saw).toBe("Remove your vote, 1 vote");
          await expect(voteButton(voter.page, target.title)).toBeInViewport();
        }
        expect(stored).toBe(1);
        attempts.push({ variant: v.name.slice(0, 2), n: i + 1, sent: mine.length, status: actionsText(mine), stored, saw, lost: stored !== 1 && !saw.includes("error:") });
        continue;
      }
      if (v.click === "as-soon-as-shown") {
        await voter.page.goto("/");
      } else {
        // The list already shows the idea; typing the rest of its title makes the board ask again 300 ms later.
        await voter.page.goto(`/?q=${encodeURIComponent(word)}`);
        await expect(voteButton(voter.page, target.title)).toBeVisible();
      }
      const before = sent.length;
      const box = search(voter.page);
      await box.click();
      await box.press("End");
      if (v.click === "as-soon-as-shown") {
        await box.pressSequentially(`${word}${tail}`, { delay: 60 });
        await voteButton(voter.page, target.title).click();
      } else if (v.click === "after-typing") {
        await box.pressSequentially(tail, { delay: 40 });
        await voteButton(voter.page, target.title).click();
      } else {
        const redraw = voter.page.waitForRequest(isRsc);
        await box.pressSequentially(tail, { delay: 40 });
        await redraw;
        await voteButton(voter.page, target.title).click();
      }
      const saw = await voteSeen(voter.page, target.title);
      const stored = await votesOf(target.id, voterId);
      const mine = sent.slice(before);
      attempts.push({
        variant: v.name.slice(0, 2),
        n: i + 1,
        sent: mine.length,
        status: actionsText(mine),
        stored,
        saw,
        lost: stored !== 1 && !saw.includes("error:"),
      });
    }
    const lost = summarize(v.name, attempts);
    await voter.context.close();
    expect(lost, "attempts lost without an error").toEqual([]);
  });
}

type MessageVariant = { name: string; slow: Slow; how: "at-once-after-open" | "after-a-vote" | "own-request-stalled"; tries?: number };

const MESSAGE_VARIANTS: MessageVariant[] = [
  { name: "M1 send at once after /contact opens (typed and sent as soon as the box is there)", slow: {}, how: "at-once-after-open" },
  { name: "M2 send right after a vote in the same window (footer link, then type and send)", slow: {}, how: "after-a-vote" },
  { name: "M3 as M1, before the page's scripts have started (scripts slowed by 1.5 s)", slow: { scripts: 1500 }, how: "at-once-after-open" },
  { name: "M4 as M2, page requests slowed by 1.5 s", slow: { pages: 1500 }, how: "after-a-vote" },
  // M5 (MW1c): the message's own request has no answer; after the time limit it says so, keeping the text.
  { name: "M5 send when the message's own request has no answer (a stalled connection)", slow: {}, how: "own-request-stalled", tries: 4 },
];
/** Five messages an hour per person (the database's limit): each variant uses two senders. */
const MESSAGE_TRIES = 10;

for (const v of MESSAGE_VARIANTS) {
  const tries = v.tries ?? MESSAGE_TRIES;
  test(`lost messages: ${v.name}, ${tries} times (task MW1b)`, async ({ browser, baseURL }) => {
    test.setTimeout(tries * 40_000);
    const attempts: Attempt[] = [];
    const ideas = await makeIdeas(`Quoll${v.name.slice(1, 2)}x${RUN}`, tries, await userId(ownerEmail));
    for (let s = 0; s < 2; s++) {
      const email = who.email(`sender-${v.name.slice(0, 2).toLowerCase()}-${s}`);
      const sender = await context(browser, baseURL!);
      await signIn(sender.page, baseURL!, email, `Sender ${v.name.slice(0, 2)}${s}`);
      await slowDown(sender.context, v.slow);
      const sent = watchActions(sender.page);
      for (let k = 0; k < tries / 2; k++) {
        const i = s * (tries / 2) + k;
        const body = `MW1b ${v.name.slice(0, 2)} message ${i + 1} ${RUN}`;
        let before = sent.length;
        let held: Route | null = null;
        if (v.how === "after-a-vote") {
          await sender.page.goto(`/?q=${encodeURIComponent(ideas[i]!.title)}`);
          await voteButton(sender.page, ideas[i]!.title).click();
          // Straight on to Contact the owner, without waiting for the vote's answer.
          await sender.page.locator("footer.site-footer").getByRole("link", { name: "Contact the owner" }).click();
          before = sent.length;
        } else if (v.how === "own-request-stalled") {
          await sender.page.goto("/contact");
          await sender.page.waitForLoadState("load");
          held = null;
          await sender.page.route(
            (url) => url.pathname === "/contact",
            async (route) => {
              if (route.request().method() === "POST" && held === null) {
                held = route; // no answer, until released below
                return;
              }
              await route.continue().catch(() => undefined);
            },
          );
        } else {
          await sender.page.goto("/contact", { waitUntil: "commit" });
        }
        const box = contactForm(sender.page).getByLabel("Your message");
        if (v.how === "at-once-after-open") {
          // As a person does, as soon as the box shows: click into it, type, click Send, without Playwright's waiting.
          await box.waitFor();
          const b = (await box.boundingBox())!;
          await sender.page.mouse.click(b.x + 20, b.y + 20);
          await sender.page.keyboard.type(body, { delay: 5 });
          const send = (await contactForm(sender.page).getByRole("button", { name: "Send message" }).boundingBox())!;
          await sender.page.mouse.click(send.x + send.width / 2, send.y + send.height / 2);
        } else {
          await box.fill(body);
          await contactForm(sender.page).getByRole("button", { name: "Send message" }).click();
        }
        const clicked = Date.now();
        let saw = await messageSeen(sender.page);
        const stored = await messagesWith(body);
        const mine = sent.slice(before);
        if (v.how === "own-request-stalled") {
          // MW1c: words after the time limit, the text kept, Send usable again.
          const waited = Date.now() - clicked;
          expect(saw).toBe(`error: ${MESSAGE_WORDS.notSent}`);
          expect(waited).toBeGreaterThanOrEqual(ANSWER_TIME_LIMIT_MS - 500);
          const form = contactForm(sender.page);
          await expect(form.getByLabel("Your message")).toHaveValue(body);
          await expect(form.getByRole("button", { name: "Send message" })).toBeEnabled();
          // The connection comes back: the late answer still shows, and the message is stored once.
          await held!.continue().catch(() => undefined);
          await expect(form.getByRole("status")).toHaveText(MESSAGE_WORDS.sent, { timeout: SETTLE });
          await expect(form.getByLabel("Your message")).toHaveValue("");
          const later = await messagesWith(body);
          expect(later).toBe(1);
          saw = `${saw} (after ${(waited / 1000).toFixed(1)} s; text kept, Send usable); once answered: "${MESSAGE_WORDS.sent}", stored ${later}`;
        }
        attempts.push({
          variant: v.name.slice(0, 2),
          n: i + 1,
          sent: mine.length,
          status: actionsText(mine),
          stored,
          saw,
          lost: stored !== 1 && !saw.includes("error:"),
        });
        await sender.page.unrouteAll({ behavior: "ignoreErrors" });
        if (v.how === "after-a-vote") {
          const voteStored = await votesOf(ideas[i]!.id, await userId(email));
          print("vote-before-message", { variant: v.name.slice(0, 2), n: i + 1, voteStored });
        }
      }
      await sender.context.close();
    }
    const lost = summarize(v.name, attempts);
    expect(lost, "messages lost without an error").toEqual([]);
  });
}
