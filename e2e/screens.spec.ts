// F5: the screens, against LOCAL Supabase (Lumen seed). Visitor: read the
// board, tabs, search, sort, an idea, the changelog. Signed in: post an idea
// with similar ideas, vote twice gives one vote, unvote, comment, and the
// rate-limit message. Every change is undone by removing the test people.
import { expect, test, type Page } from "./fixtures";
import { admin, apiAs, boardId, ideaId, people, signIn, userId, viewerState, voteCount } from "./helpers";

const who = people("screens");
test.afterAll(() => who.cleanUp());

// The browser never calls Supabase itself (task F5b): the fixture in
// e2e/fixtures.ts blocks it for every test in this file.

const rows = (page: Page) => page.getByTestId("idea-row");
const titles = (page: Page) => rows(page).locator(".idea-title");
// The current tab is not a link (task F5d), so tabs are found by their class.
const tab = (page: Page, name: string) => page.getByRole("navigation", { name: "Ideas by status" }).locator(".tab").filter({ hasText: new RegExp(`^${name} \\d+$`) });
const voteIn = (page: Page, title: string) => rows(page).filter({ hasText: title }).getByRole("button", { name: new RegExp(`: ${title}$`) });

test("a visitor reads the board: tabs, search, sort, an idea and the changelog", async ({ page }) => {
  await page.goto("/");
  await expect(page.getByRole("heading", { level: 1, name: "What should Lumen do next?" })).toBeVisible();
  await expect(viewerState(page)).toHaveText("Viewing as visitor");

  // Tabs: Open is first; each tab has its count (Lumen seed: 4, 2, 1, 3).
  await expect(tab(page, "Open")).toHaveAttribute("aria-current", "page");
  await expect(tab(page, "Open")).toHaveText("Open 4");
  await expect(tab(page, "Planned")).toHaveText("Planned 2");
  await expect(tab(page, "Building")).toHaveText("Building 1");
  await expect(tab(page, "Shipped")).toHaveText("Shipped 3");
  await expect(titles(page)).toHaveText(["Sync between two laptops", "Search inside attachments", "Share a note by link", "Tag notes by colour"]);
  await expect(rows(page).first().locator(".chip")).toHaveText("Open");
  await expect(rows(page).first()).toContainText("2 comments");

  await tab(page, "Planned").click();
  await expect(page).toHaveURL(/\/\?tab=planned$/);
  await expect(titles(page)).toHaveText(["Dark mode for the editor", "Offline mode"]);
  await expect(rows(page).first().getByRole("link", { name: "Sign in to vote for Dark mode for the editor, 214 votes" })).toBeVisible();

  // Sort (task F5c): one button with the order's icon and name, and a menu of both orders.
  // By mouse: Newest, then Most votes again.
  await tab(page, "Open").click();
  const sortButton = page.getByRole("button", { name: "Sort ideas: Most votes" });
  await expect(sortButton).toHaveText("Most votes");
  await expect(sortButton).toHaveAttribute("aria-expanded", "false");
  await sortButton.click();
  const sortMenu = page.getByRole("menu", { name: "Sort ideas" });
  await expect(sortMenu.getByRole("menuitemradio")).toHaveText(["Most votes", "Newest"]);
  await expect(sortMenu.getByRole("menuitemradio", { name: "Most votes" })).toHaveAttribute("aria-checked", "true");
  await expect(sortMenu.getByRole("menuitemradio", { name: "Newest" })).toHaveAttribute("aria-checked", "false");
  await expect(sortMenu.locator("svg")).toHaveCount(3); // an icon on each choice, and the tick
  await sortMenu.getByRole("menuitemradio", { name: "Newest" }).click();
  await expect(page).toHaveURL(/\/\?sort=new$/);
  await expect(sortMenu).toHaveCount(0);
  await expect(page.getByRole("button", { name: "Sort ideas: Newest" })).toHaveText("Newest");
  await expect(titles(page)).toHaveText(["Tag notes by colour", "Share a note by link", "Search inside attachments", "Sync between two laptops"]);
  await page.getByRole("button", { name: "Sort ideas: Newest" }).click();
  await expect(sortMenu.getByRole("menuitemradio", { name: "Newest" })).toHaveAttribute("aria-checked", "true");
  await sortMenu.getByRole("menuitemradio", { name: "Most votes" }).click();
  await expect(page).toHaveURL(/\/$/);
  await expect(titles(page)).toHaveText(["Sync between two laptops", "Search inside attachments", "Share a note by link", "Tag notes by colour"]);

  // By keyboard: Tab to the button, Return opens the menu on the current order,
  // the arrow keys move, Escape closes, Return chooses.
  await page.getByRole("searchbox", { name: "Search ideas" }).focus();
  await page.keyboard.press("Tab");
  await expect(sortButton).toBeFocused();
  await page.keyboard.press("Enter");
  await expect(sortButton).toHaveAttribute("aria-expanded", "true");
  await expect(sortMenu.getByRole("menuitemradio", { name: "Most votes" })).toBeFocused();
  await page.keyboard.press("Escape");
  await expect(sortMenu).toHaveCount(0);
  await expect(sortButton).toBeFocused();
  await page.keyboard.press("ArrowDown");
  await expect(sortMenu.getByRole("menuitemradio", { name: "Most votes" })).toBeFocused();
  await page.keyboard.press("ArrowDown");
  await expect(sortMenu.getByRole("menuitemradio", { name: "Newest" })).toBeFocused();
  await page.keyboard.press("Enter");
  await expect(page).toHaveURL(/\/\?sort=new$/);
  await expect(titles(page)).toHaveText(["Tag notes by colour", "Share a note by link", "Search inside attachments", "Sync between two laptops"]);
  const newest = page.getByRole("button", { name: "Sort ideas: Newest" });
  await expect(newest).toBeFocused();
  await page.keyboard.press("Enter");
  await expect(sortMenu.getByRole("menuitemradio", { name: "Newest" })).toBeFocused();
  await page.keyboard.press("ArrowUp");
  await expect(sortMenu.getByRole("menuitemradio", { name: "Most votes" })).toBeFocused();
  await page.keyboard.press("Enter");
  await expect(page).toHaveURL(/\/$/);
  await expect(titles(page)).toHaveText(["Sync between two laptops", "Search inside attachments", "Share a note by link", "Tag notes by colour"]);
  // The order stays in the address: a page opened with ?sort=new shows Newest.
  await page.goto("/?tab=shipped&sort=new");
  await expect(page.getByRole("button", { name: "Sort ideas: Newest" })).toBeVisible();

  await page.goto("/");
  // Search: similar_ideas on titles and details, within the tab; 300 ms after typing.
  const search = page.getByRole("searchbox", { name: "Search ideas" });
  await search.fill("laptop");
  await expect(page).toHaveURL(/\/\?q=laptop$/);
  await expect(titles(page)).toHaveText(["Sync between two laptops"]);
  await search.fill("pdfs");
  await expect(page).toHaveURL(/\/\?q=pdfs$/); // "PDFs" is only in the details of "Search inside attachments"
  await expect(titles(page)).toHaveText(["Search inside attachments"]);
  await search.fill("zx");
  await expect(page.getByText("Type at least 3 characters to search.")).toBeVisible();
  await search.fill("qqqqqq");
  await expect(page.getByText("No ideas match your search.")).toBeVisible();
  await page.goto("/?tab=building&q=markdown");
  await expect(titles(page)).toHaveText(["Export notes to Markdown"]);
  await expect(page.getByRole("searchbox", { name: "Search ideas" })).toHaveValue("markdown");

  // An idea: details, comments newest last, no comment box for a visitor.
  await page.goto("/?tab=planned");
  await page.getByRole("link", { name: "Dark mode for the editor", exact: true }).click();
  await expect(page.getByRole("heading", { level: 1, name: "Dark mode for the editor" })).toBeVisible();
  await expect(page.getByText("Posted by Mira K. on Oct 3, 2026")).toBeVisible();
  await expect(page.getByRole("heading", { name: "3 comments" })).toBeVisible();
  await expect(page.getByTestId("comment").locator(".comment-head")).toContainText(["Tom R.", "Sam P.", "Ana"]);
  await expect(page.getByRole("textbox", { name: "Add a comment" })).toHaveCount(0);
  await page.getByRole("link", { name: "Sign in to comment" }).click();
  await expect(page).toHaveURL(/\/sign-in\?next=%2Fideas%2F\d+$/);
  await expect(page.getByRole("heading", { name: "Sign in to vote and post" })).toBeVisible();

  // The changelog, newest first, each line linking to its idea.
  await page.goto("/changelog");
  await expect(page.getByRole("heading", { level: 1, name: "What shipped in Lumen" })).toBeVisible();
  await expect(page.getByTestId("release").locator(".release-date strong")).toHaveText(["Nov 3, 2026", "Sep 18, 2026"]);
  await page.getByRole("link", { name: "See the idea, 96 votes" }).click();
  await expect(page.getByRole("heading", { level: 1, name: "Keyboard shortcut cheat sheet" })).toBeVisible();
});

test("the header never links to the page you are on; the changelog has Back to the board (task F5c)", async ({ page }) => {
  const header = page.locator("header.site-header");
  // The board: "Changelog" leads to the changelog; the board's name is not a link here.
  await page.goto("/");
  await expect(header.getByRole("link", { name: "Lumen, all ideas" })).toHaveCount(0);
  await expect(header.locator(".brand")).toContainText("Feedback and roadmap");
  await header.getByRole("link", { name: "Changelog", exact: true }).click();
  await expect(page).toHaveURL(/\/changelog$/);

  // The changelog (Changelog.dc.html): "Lumen Changelog", the state pill and "Back to the board".
  await expect(header.locator(".brand")).toHaveText("LLumenChangelog");
  await expect(header.getByRole("link", { name: "Changelog", exact: true })).toHaveCount(0);
  await expect(header.getByRole("link", { name: "Lumen, all ideas" })).toHaveCount(0);
  await expect(viewerState(page)).toHaveText("Viewing as visitor");
  await expect(header.getByRole("link")).toHaveText(["Back to the board", "Sign in"]);
  await header.getByRole("link", { name: "Back to the board" }).click();
  await expect(page).toHaveURL(/\/$/);
  await expect(page.getByRole("heading", { level: 1, name: "What should Lumen do next?" })).toBeVisible();

  // Any other page keeps the Changelog link and the board's name as a link; /sign-in has no Sign in button.
  await page.goto(`/ideas/${await ideaId("Dark mode for the editor")}`);
  await expect(header.getByRole("link", { name: "Lumen, all ideas" })).toBeVisible();
  await expect(header.getByRole("link")).toHaveText([/Lumen/, "Changelog", "Sign in"]);
  await page.goto("/sign-in");
  await expect(header.getByRole("link")).toHaveText([/Lumen/, "Changelog"]);
});

test("nothing links to the page you are on: the footer, the tabs and the sort menu (task F5d)", async ({ page }) => {
  const footer = page.locator("footer.site-footer");
  // The board: the footer leads to the changelog and to Contact the owner (task CT1).
  await page.goto("/");
  await expect(footer).toHaveText("Lumen runs on Feedbox, a free, open-source feedback board. See what shipped · Contact the owner");
  await expect(footer.locator('a[href="/changelog"]')).toHaveCount(1);
  await expect(footer.getByRole("link", { name: "See what shipped" })).toBeVisible();
  await expect(footer.getByRole("link", { name: "Contact the owner" })).toHaveAttribute("href", "/contact");

  // The current tab is not a link; the other tabs are.
  const tabs = page.getByRole("navigation", { name: "Ideas by status" });
  await expect(tabs.getByRole("link")).toHaveText(["Planned 2", "Building 1", "Shipped 3"]);
  await expect(tab(page, "Open")).toHaveAttribute("aria-current", "page");

  // The sort menu: the ticked order is not a link; choosing it (Return) only closes the menu.
  await page.getByRole("button", { name: "Sort ideas: Most votes" }).click();
  const sortMenu = page.getByRole("menu", { name: "Sort ideas" });
  await expect(sortMenu.locator("a")).toHaveCount(1);
  await expect(sortMenu.locator("a")).toHaveAttribute("href", "/?sort=new");
  await expect(sortMenu.getByRole("menuitemradio", { name: "Most votes" })).toBeFocused();
  await page.keyboard.press("Enter");
  await expect(sortMenu).toHaveCount(0);
  await expect(page).toHaveURL(/\/$/);
  await expect(page.getByRole("button", { name: "Sort ideas: Most votes" })).toBeFocused();

  // The changelog: the footer keeps its words but has no link to the changelog.
  await footer.getByRole("link", { name: "See what shipped" }).click();
  await expect(page).toHaveURL(/\/changelog$/);
  await expect(page.getByRole("heading", { level: 1, name: "What shipped in Lumen" })).toBeVisible();
  await expect(footer).toHaveText("Lumen runs on Feedbox, a free, open-source feedback board. Contact the owner");
  await expect(footer.locator('a[href="/changelog"]')).toHaveCount(0);
  await expect(footer.getByRole("link")).toHaveText(["Contact the owner"]);

  // Contact the owner (task CT1): the footer has no link to /contact there.
  await footer.getByRole("link", { name: "Contact the owner" }).click();
  await expect(page).toHaveURL(/\/contact$/);
  await expect(footer).toHaveText("Lumen runs on Feedbox, a free, open-source feedback board. See what shipped");
  await expect(footer.getByRole("link")).toHaveText(["See what shipped"]);

  // Every page a visitor can open: no link anywhere on it leads to its own address.
  const pages = ["/", "/?tab=planned", "/?sort=new", "/?q=sync", "/changelog", `/ideas/${await ideaId("Dark mode for the editor")}`, "/sign-in", "/sign-in?next=%2Fchangelog", "/contact"];
  for (const path of pages) {
    await page.goto(path);
    await expect(page.locator("header.site-header")).toBeVisible();
    const self = await page.evaluate(() =>
      [...document.querySelectorAll("a[href]")].filter((a) => (a as HTMLAnchorElement).href === location.href).map((a) => a.outerHTML.slice(0, 120)),
    );
    expect(self, `links to ${path} on ${path}`).toEqual([]);
  }
});

test("a visitor on a phone (390 px) sees the board and the header state", async ({ browser }) => {
  const context = await browser.newContext({ viewport: { width: 390, height: 844 }, colorScheme: "dark" });
  const page = await context.newPage();
  await page.goto("/?tab=planned");
  await expect(viewerState(page)).toHaveText("Viewing as visitor");
  await expect(page.getByRole("link", { name: "Post an idea" })).toBeVisible();
  await expect(titles(page)).toHaveText(["Dark mode for the editor", "Offline mode"]);
  // The sort button fits beside the search box, on the same row (task F5c), and its menu works.
  const search = await page.locator("label.search").boundingBox();
  const sort = page.getByRole("button", { name: "Sort ideas: Most votes" });
  const sortBox = await sort.boundingBox();
  expect(Math.abs(search!.y - sortBox!.y)).toBeLessThan(2);
  expect(sortBox!.x).toBeGreaterThan(search!.x + search!.width);
  expect(sortBox!.x + sortBox!.width).toBeLessThanOrEqual(390 - 16 + 1);
  await sort.click();
  await page.getByRole("menuitemradio", { name: "Newest" }).click();
  await expect(page).toHaveURL(/\/\?tab=planned&sort=new$/);
  await expect(titles(page)).toHaveText(["Dark mode for the editor", "Offline mode"]);
  await expect(page.getByRole("button", { name: "Sort ideas: Newest" })).toBeVisible();
  // Nothing is wider than the phone.
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(390);
  // Dark: the page background is the design's dark --bg.
  expect(await page.evaluate(() => getComputedStyle(document.body).backgroundColor)).toBe("rgb(15, 17, 21)");
  await context.close();
});

test("signed in: post with similar ideas, vote twice gives one vote, unvote, comment", async ({ page, baseURL }) => {
  const email = who.email("sam");
  await page.goto("/");
  await page.getByRole("link", { name: "Sign in", exact: true }).click();
  await signIn(page, baseURL!, email, "E2E Sam");
  await expect(viewerState(page)).toHaveText("Signed in as E2E Sam");

  // Post an idea: similar ideas appear while typing (3 or more characters).
  await page.getByRole("link", { name: "Post an idea" }).click();
  await expect(page).toHaveURL(/\/ideas\/new$/);
  const similar = page.getByRole("complementary", { name: "Similar ideas" });
  await expect(similar.getByRole("heading")).toHaveText("Similar ideas appear as you type");
  await page.getByLabel("Title").fill("Sy");
  await page.waitForTimeout(600);
  await expect(similar.getByRole("heading")).toHaveText("Similar ideas appear as you type");
  await page.getByLabel("Title").fill("Sync notes");
  await expect(similar.getByRole("heading")).toHaveText("Similar ideas already on the board");
  const syncCard = similar.getByTestId("similar-idea").filter({ hasText: "Sync between two laptops" });
  await expect(syncCard).toContainText("73");
  await expect(syncCard.locator(".chip")).toHaveText("Open");

  // Return in Title does not post (task F5b): it moves on to Details, and the similar ideas stay.
  await page.getByLabel("Title").press("Enter");
  await expect(page.getByLabel("Details")).toBeFocused();
  await page.waitForTimeout(1000);
  await expect(page).toHaveURL(/\/ideas\/new$/);
  await expect(syncCard).toBeVisible();
  const posted = await admin.from("ideas").select("id", { count: "exact", head: true }).eq("author_id", await userId(email));
  expect(posted.count, "ideas posted by pressing Return in Title").toBe(0);

  // Each similar idea has its own Vote button.
  await syncCard.getByRole("button", { name: "Vote for Sync between two laptops" }).click();
  await expect(syncCard.getByRole("button", { name: "Remove your vote from Sync between two laptops" })).toHaveAttribute("aria-pressed", "true");
  await expect(syncCard.getByTestId("vote-count")).toHaveText("74");
  await expect.poll(() => voteCount("Sync between two laptops")).toBe(74);

  // Post it anyway; the author's vote is cast with it.
  await page.getByLabel("Title").fill("Sync notes over the local network");
  await page.getByLabel("Details").fill("Two laptops on the same Wi-Fi should sync without a cloud account.\n\nA button is enough.");
  await page.getByRole("button", { name: "Post idea" }).click();
  await expect(page).toHaveURL(/\/ideas\/\d+$/);
  await expect(page.getByRole("heading", { level: 1, name: "Sync notes over the local network" })).toBeVisible();
  await expect(page.getByText("Posted by E2E Sam on")).toBeVisible();
  await expect(page.locator(".idea-body p")).toHaveText(["Two laptops on the same Wi-Fi should sync without a cloud account.", "A button is enough."]);
  await expect(page.getByRole("button", { name: /^Remove your vote, 1 vote: / })).toHaveAttribute("aria-pressed", "true");

  // Vote twice gives one vote: a double click, a reload, and a second insert through the API.
  await page.goto("/");
  const before = await voteCount("Search inside attachments");
  await voteIn(page, "Search inside attachments").dblclick();
  await expect(voteIn(page, "Search inside attachments")).toHaveAttribute("aria-pressed", "true");
  await expect(voteIn(page, "Search inside attachments").getByTestId("vote-count")).toHaveText(String(before + 1));
  await page.reload();
  await expect(voteIn(page, "Search inside attachments")).toHaveAttribute("aria-pressed", "true");
  await expect(voteIn(page, "Search inside attachments").getByTestId("vote-count")).toHaveText(String(before + 1));
  const api = await apiAs(email, baseURL!);
  const second = await api.from("votes").insert({ idea_id: await ideaId("Search inside attachments") });
  expect(second.error?.code).toBe("23505");
  expect(await voteCount("Search inside attachments")).toBe(before + 1);

  // Unvote.
  await voteIn(page, "Search inside attachments").click();
  await expect(voteIn(page, "Search inside attachments")).toHaveAttribute("aria-pressed", "false");
  await expect(voteIn(page, "Search inside attachments").getByTestId("vote-count")).toHaveText(String(before));
  await page.reload();
  await expect(voteIn(page, "Search inside attachments")).toHaveAttribute("aria-pressed", "false");
  expect(await voteCount("Search inside attachments")).toBe(before);

  // Comment: newest last, with the name, and the count goes up.
  await page.getByRole("link", { name: "Search inside attachments", exact: true }).click();
  await expect(page.getByRole("heading", { name: "0 comments" })).toBeVisible();
  await page.getByRole("textbox", { name: "Add a comment" }).fill("Scanned receipts would be the main use for me.");
  await page.getByRole("button", { name: "Post comment" }).click();
  await expect(page.getByRole("heading", { name: "1 comment" })).toBeVisible();
  await expect(page.getByTestId("comment").last()).toContainText("E2E Sam");
  await expect(page.getByTestId("comment").last()).toContainText("Scanned receipts would be the main use for me.");
  await expect(page.getByRole("textbox", { name: "Add a comment" })).toHaveValue("");
  await page.getByRole("button", { name: "Post comment" }).click(); // empty: the browser refuses
  await expect(page.getByTestId("comment")).toHaveCount(1);

  // Sign out.
  await page.getByRole("button", { name: "Sign out" }).click();
  await expect(viewerState(page)).toHaveText("Viewing as visitor");
});

test("the rate limits are explained in words (F1 section 6)", async ({ page, baseURL }) => {
  const email = who.email("quick");
  await signIn(page, baseURL!, email, "E2E Quick");
  const me = await userId(email);
  const board = await boardId();
  const target = await ideaId("Tag notes by colour");

  // Five ideas in the last hour (made directly in the local database): the sixth is refused.
  await admin
    .from("ideas")
    .insert([1, 2, 3, 4, 5].map((n) => ({ board_id: board, author_id: me, title: `E2E quick idea ${n}` })))
    .throwOnError();
  await page.goto("/ideas/new");
  await page.getByLabel("Title").fill("One idea too many");
  await page.getByRole("button", { name: "Post idea" }).click();
  await expect(page.locator("p.alert")).toHaveText("You are posting quickly. Try again in a few minutes.");
  await expect(page.getByLabel("Title")).toHaveValue("One idea too many");

  // Thirty comments in the last hour: the next is refused.
  await admin
    .from("comments")
    .insert(Array.from({ length: 30 }, (_, n) => ({ idea_id: target, author_id: me, body: `E2E quick comment ${n}` })))
    .throwOnError();
  await page.goto(`/ideas/${target}`);
  await page.getByRole("textbox", { name: "Add a comment" }).fill("One comment too many");
  await page.getByRole("button", { name: "Post comment" }).click();
  await expect(page.locator("p.alert")).toHaveText("You are posting quickly. Try again in a few minutes.");
  // docs/INVARIANTS.md rule 8: the refused comment stays in the box (task OSF4).
  await expect(page.getByRole("textbox", { name: "Add a comment" })).toHaveValue("One comment too many");

  // A hundred votes in the last hour (on the five quick ideas and the author votes): the next is refused.
  const { data: quick } = await admin.from("ideas").select("id").eq("author_id", me).throwOnError();
  const ids = (quick ?? []).map((r) => r.id as number);
  const extra = Array.from({ length: 100 - ids.length }, (_, n) => n);
  // Votes are one per idea per person, so the remaining ones go on ideas made for this purpose.
  const { data: more } = await admin
    .from("ideas")
    .insert(extra.map((n) => ({ board_id: board, author_id: me, title: `E2E vote target ${n}`, status: "planned" as const })))
    .select("id")
    .throwOnError();
  expect(ids.length + (more ?? []).length).toBe(100);
  await page.goto("/");
  await voteIn(page, "Tag notes by colour").click();
  await expect(rows(page).filter({ hasText: "Tag notes by colour" }).locator("p.alert")).toHaveText(
    "You are posting quickly. Try again in a few minutes.",
  );
  await expect(voteIn(page, "Tag notes by colour")).toHaveAttribute("aria-pressed", "false");
});

test("everyone sees the Owner mark on an owner's comment: owner, member and visitor (task O2, decision F5-D1)", async ({ page, baseURL }) => {
  const dark = async () => `/ideas/${await ideaId("Dark mode for the editor")}`;
  const ana = () => page.getByTestId("comment").filter({ hasText: "Ana" }).locator(".owner-badge");
  const tom = () => page.getByTestId("comment").filter({ hasText: "Tom R." }).locator(".owner-badge");

  // An owner of the board.
  const email = who.email("owner");
  await signIn(page, baseURL!, email, "E2E Owner");
  await admin.from("board_owners").insert({ board_id: await boardId(), user_id: await userId(email) }).throwOnError();
  await page.goto(await dark());
  await expect(viewerState(page)).toHaveText("Signed in as owner");
  await expect(ana()).toHaveText("Owner");
  await expect(tom()).toHaveCount(0);

  // The same person as a member (no longer an owner): the database still tells them who the owners are.
  await admin.from("board_owners").delete().eq("user_id", await userId(email)).throwOnError();
  await page.goto(await dark());
  await expect(viewerState(page)).toHaveText("Signed in as E2E Owner");
  await expect(ana()).toHaveText("Owner");
  await expect(tom()).toHaveCount(0);
  await expect(page.locator(".owner-badge")).toHaveCount(1);

  // A visitor (signed out).
  await page.getByRole("button", { name: "Sign out" }).click();
  await page.goto(await dark());
  await expect(viewerState(page)).toHaveText("Viewing as visitor");
  await expect(ana()).toHaveText("Owner");
  await expect(tom()).toHaveCount(0);
  await expect(page.locator(".owner-badge")).toHaveCount(1);
});

test("dates are shown in the viewer's own time zone: an evening post in California (task F5b)", async ({ browser, baseURL }) => {
  const email = who.email("dates");
  await apiAs(email, baseURL!); // creates the person
  const me = await userId(email);
  await admin.from("profiles").update({ display_name: "E2E Dates" }).eq("id", me).throwOnError();
  // Posted at 5:04 PM on Nov 17, 2026, Pacific time: already 01:04 on Nov 18 in UTC.
  const at = "2026-11-18T01:04:00Z";
  const { data: idea } = await admin
    .from("ideas")
    .insert({ board_id: await boardId(), author_id: me, title: "E2E evening idea" })
    .select("id")
    .single()
    .throwOnError();
  await admin.from("ideas").update({ created_at: at }).eq("id", idea!.id).throwOnError();
  await admin.from("comments").insert({ idea_id: idea!.id, author_id: me, body: "E2E evening comment" }).throwOnError();
  await admin.from("comments").update({ created_at: at }).eq("idea_id", idea!.id).throwOnError();

  for (const [timezoneId, date, monthDay] of [
    ["America/Los_Angeles", "Nov 17, 2026", "Nov 17"],
    ["Europe/Berlin", "Nov 18, 2026", "Nov 18"],
  ] as const) {
    const context = await browser.newContext({ baseURL, timezoneId });
    const page = await context.newPage();
    await page.goto(`/ideas/${idea!.id}`);
    await expect(page.locator(".idea-byline"), timezoneId).toHaveText(`Posted by E2E Dates on ${date}`);
    const time = page.getByTestId("comment").locator("time");
    await expect(time, timezoneId).toHaveText(monthDay);
    await expect(time, timezoneId).toHaveAttribute("title", date);
    await context.close();
  }
});
