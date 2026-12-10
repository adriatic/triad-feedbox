// Task EDIT1: editing an idea's title and details, against LOCAL Supabase
// (Lumen seed). An owner edits any idea; its author edits it only while it is
// Open; another member and a visitor see no Edit button, and the database
// refuses them anyway. After a save the page shows the new text and "Edited"
// with the date. A late answer keeps the text, and saving again stores one
// edit. The test people go at the end, and their ideas with them.
import type { Browser, BrowserContext, Route } from "@playwright/test";
import { EDIT_NOT_SAVED } from "@/lib/feedbox";
import { admin, apiAs, boardId, ideaId, people, signIn, userId } from "./helpers";
import { expect, test, type Page } from "./fixtures";

const who = people("edit");
const RUN = `${Date.now()}`;
const OWNERS_IDEA = `E2E edit: an idea for the owner ${RUN}`;
const AUTHORS_IDEA = `E2E edit: the author's idea ${RUN}`;
const MOVED_IDEA = `E2E edit: an idea that moves on ${RUN}`;
const LATE_IDEA = `E2E edit: a late answer ${RUN}`;
let ownerEmail = "";
let authorEmail = "";
let otherEmail = "";

test.beforeAll(async ({ browser, baseURL }) => {
  ownerEmail = who.email("owner");
  authorEmail = who.email("author");
  otherEmail = who.email("other");
  for (const [email, name] of [[ownerEmail, "E2E Edit Owner"], [authorEmail, "E2E Edit Author"], [otherEmail, "E2E Edit Other"]] as const) {
    const context = await browser.newContext({ baseURL });
    await signIn(await context.newPage(), baseURL!, email, name);
    await context.close();
  }
  const board = await boardId();
  await admin.from("board_owners").insert({ board_id: board, user_id: await userId(ownerEmail) }).throwOnError();
  const author = await userId(authorEmail);
  await admin.from("ideas").insert([
    { board_id: board, author_id: author, title: OWNERS_IDEA, body: "Written by the author.", status: "planned" },
    { board_id: board, author_id: author, title: AUTHORS_IDEA, body: "First words.", status: "open" },
    { board_id: board, author_id: author, title: MOVED_IDEA, body: "Still Open when the form opens.", status: "open" },
    { board_id: board, author_id: author, title: LATE_IDEA, body: "Before.", status: "open" },
  ]).throwOnError();
});

test.afterAll(async () => {
  await who.cleanUp();
});

async function as(browser: Browser, baseURL: string, email: string | null): Promise<{ context: BrowserContext; page: Page }> {
  const context = await browser.newContext({ baseURL });
  const page = await context.newPage();
  if (email) await signIn(page, baseURL, email, null);
  return { context, page };
}

const editButton = (page: Page) => page.getByRole("button", { name: "Edit idea" });
const editForm = (page: Page) => page.getByRole("form", { name: "Edit idea" });
const row = async (title: string) =>
  (await admin.from("ideas").select("title, body, status, vote_count, edited_at").eq("id", await ideaId(title)).single().throwOnError()).data!;

test("an owner edits an idea that is no longer Open; the page shows the new text and Edited with the date (task EDIT1)", async ({ browser, baseURL }) => {
  const id = await ideaId(OWNERS_IDEA);
  const { context, page } = await as(browser, baseURL!, ownerEmail);
  await page.goto(`/ideas/${id}`);
  await expect(page.getByTestId("owner-tools")).toBeVisible();
  await expect(page.getByTestId("edited-mark")).toHaveCount(0);
  await editButton(page).click();
  const form = editForm(page);
  await expect(form.getByLabel("Title")).toHaveValue(OWNERS_IDEA);
  await expect(form.getByLabel("Details")).toHaveValue("Written by the author.");
  const title = `${OWNERS_IDEA}, clearer`;
  await form.getByLabel("Title").fill(title);
  await form.getByLabel("Details").fill("Made clearer by an owner.");
  await form.getByRole("button", { name: "Save" }).click();

  await expect(page.getByRole("heading", { level: 1 })).toHaveText(title);
  await expect(page.locator(".idea-article")).toContainText("Made clearer by an owner.");
  await expect(page.getByTestId("edited-mark")).toContainText(/Edited \w/);
  await expect(editForm(page)).toHaveCount(0);
  const stored = await row(title);
  expect(stored).toMatchObject({ title, body: "Made clearer by an owner.", status: "planned", vote_count: 1 }); // the author's own vote, untouched
  expect(stored.edited_at).not.toBeNull();
  await context.close();
});

test("the author edits their Open idea; Cancel keeps the old text; once it is Planned the button is gone and the database refuses (task EDIT1)", async ({ browser, baseURL }) => {
  const id = await ideaId(AUTHORS_IDEA);
  const { context, page } = await as(browser, baseURL!, authorEmail);
  await page.goto(`/ideas/${id}`);
  await expect(page.getByTestId("owner-tools")).toHaveCount(0);

  await editButton(page).click();
  await editForm(page).getByLabel("Title").fill("Not this");
  await editForm(page).getByRole("button", { name: "Cancel" }).click();
  await expect(editForm(page)).toHaveCount(0);
  await expect(page.getByRole("heading", { level: 1 })).toHaveText(AUTHORS_IDEA);
  await editButton(page).click();
  await expect(editForm(page).getByLabel("Title")).toHaveValue(AUTHORS_IDEA);

  const title = `${AUTHORS_IDEA}, edited`;
  await editForm(page).getByLabel("Title").fill(title);
  await editForm(page).getByLabel("Details").fill("Better words.");
  await editForm(page).getByRole("button", { name: "Save" }).click();
  await expect(page.getByRole("heading", { level: 1 })).toHaveText(title);
  await expect(page.getByTestId("edited-mark")).toContainText("Edited");
  expect((await row(title)).edited_at).not.toBeNull();

  await admin.from("ideas").update({ status: "planned" }).eq("id", id).throwOnError();
  await page.reload();
  await expect(page.getByRole("heading", { level: 1 })).toHaveText(title);
  await expect(editButton(page)).toHaveCount(0);
  const api = await apiAs(authorEmail, baseURL!);
  const { error } = await api.rpc("edit_idea", { p_idea_id: id, p_title: "Changed by hand", p_body: "" });
  expect(error?.message).toBe("This idea is no longer Open, so only an owner can edit it now.");
  expect((await row(title)).title).toBe(title);
  await context.close();
});

test("a refusal is shown in words and the text is kept: the idea moved on while its author was editing (task EDIT1)", async ({ browser, baseURL }) => {
  const id = await ideaId(MOVED_IDEA);
  const { context, page } = await as(browser, baseURL!, authorEmail);
  await page.goto(`/ideas/${id}`);
  await editButton(page).click();
  await editForm(page).getByLabel("Title").fill("E2E edit: typed while it moved on");
  await admin.from("ideas").update({ status: "building" }).eq("id", id).throwOnError();
  await editForm(page).getByRole("button", { name: "Save" }).click();
  await expect(editForm(page).getByRole("alert")).toHaveText("This idea is no longer Open, so only an owner can edit it now.");
  await expect(editForm(page).getByLabel("Title")).toHaveValue("E2E edit: typed while it moved on");
  expect((await row(MOVED_IDEA)).edited_at).toBeNull();
  await context.close();
});

test("another member and a visitor see no Edit button, and the database refuses the member (task EDIT1)", async ({ browser, baseURL }) => {
  const id = await ideaId(LATE_IDEA); // Open, by the author
  const member = await as(browser, baseURL!, otherEmail);
  await member.page.goto(`/ideas/${id}`);
  await expect(member.page.getByRole("heading", { level: 1 })).toHaveText(LATE_IDEA);
  await expect(editButton(member.page)).toHaveCount(0);
  const visitor = await as(browser, baseURL!, null);
  await visitor.page.goto(`/ideas/${id}`);
  await expect(visitor.page.getByRole("heading", { level: 1 })).toHaveText(LATE_IDEA);
  await expect(editButton(visitor.page)).toHaveCount(0);

  const api = await apiAs(otherEmail, baseURL!);
  const { error } = await api.rpc("edit_idea", { p_idea_id: id, p_title: "Changed by someone else", p_body: "" });
  expect(error?.message).toBe("Only the idea's author or an owner of this board can edit it.");
  expect(await row(LATE_IDEA)).toMatchObject({ title: LATE_IDEA, body: "Before.", edited_at: null });
  await member.context.close();
  await visitor.context.close();
});

test("Save: a late answer keeps the text and says so; Save again stores the one edit (task EDIT1)", async ({ browser, baseURL }) => {
  test.setTimeout(90_000);
  const id = await ideaId(LATE_IDEA);
  const { context, page } = await as(browser, baseURL!, authorEmail);
  await page.goto(`/ideas/${id}`);
  await page.waitForLoadState("load");
  // The first Save reaches the server, which stores the edit; its answer is held.
  let posts = 0;
  let release: () => void = () => {};
  const held = new Promise<void>((resolve) => (release = resolve));
  await page.route(
    (url) => url.pathname === `/ideas/${id}`,
    async (route: Route) => {
      const r = route.request();
      if (r.method() !== "POST" || !(r.headers()["content-type"] ?? "").startsWith("multipart/form-data")) return route.continue();
      posts += 1;
      if (posts > 1) return route.continue();
      const response = await route.fetch();
      await held;
      await route.fulfill({ response }).catch(() => undefined);
    },
  );
  const title = `${LATE_IDEA}, saved late`;
  await editButton(page).click();
  const form = editForm(page);
  await form.getByLabel("Title").fill(title);
  await form.getByLabel("Details").fill("After.");
  await form.getByRole("button", { name: "Save" }).click();
  await expect(form.getByRole("alert")).toHaveText(EDIT_NOT_SAVED, { timeout: 15_000 });
  await expect(form.getByLabel("Title")).toHaveValue(title);
  await expect(form.getByLabel("Details")).toHaveValue("After.");
  await expect(form.getByRole("button", { name: "Save" })).toBeEnabled();
  const first = await row(title);
  expect(first.edited_at).not.toBeNull();

  await form.getByRole("button", { name: "Save" }).click();
  release();
  await expect(page.getByRole("heading", { level: 1 })).toHaveText(title, { timeout: 15_000 });
  await expect(page.getByTestId("edited-mark")).toContainText("Edited");
  await page.waitForTimeout(2_000);
  const after = await row(title);
  expect(after).toMatchObject({ title, body: "After.", status: "open" });
  expect(after.edited_at).toBe(first.edited_at); // the same text again changed nothing
  await context.close();
});
