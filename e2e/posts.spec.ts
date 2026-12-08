// Task OSF4c: the Post idea and comment forms, when their answer is late or
// their request fails, against LOCAL Supabase (Lumen seed). As the contact
// form (e2e/messages.spec.ts, task OSF3): after 10 seconds the form says the
// post has not got through, keeps the text and lets the person press again;
// the form's key makes the database store the post once. A broken connection
// keeps the text too, instead of an error page. The test people go at the
// end, and their ideas and comments with them.
import type { Route } from "@playwright/test";
import { POST_NOT_SENT } from "@/lib/feedbox";
import { admin, ideaId, people, signIn } from "./helpers";
import { expect, test, type Page } from "./fixtures";

const who = people("posts");
const RUN = `${Date.now()}`;

test.afterAll(async () => {
  await who.cleanUp();
});

/**
 * The form's own POSTs to `path` (multipart; the similar-ideas lookup is a
 * server action too, but not a form). The first one reaches the server, which
 * stores the post; then its answer is held until `release()`, or, with
 * `lose`, the connection is broken instead of answering.
 */
async function firstAnswer(page: Page, path: string, how: "late" | "lost") {
  const s = { posts: 0, release: () => {} };
  let released: () => void = () => {};
  const held = new Promise<void>((resolve) => (released = resolve));
  s.release = () => released();
  await page.route(
    (url) => url.pathname === path,
    async (route: Route) => {
      const r = route.request();
      if (r.method() !== "POST" || !(r.headers()["content-type"] ?? "").startsWith("multipart/form-data")) return route.continue();
      s.posts += 1;
      if (s.posts > 1) return route.continue();
      const response = await route.fetch(); // the server stores the post
      if (how === "lost") return route.abort("connectionreset");
      await held;
      await route.fulfill({ response }).catch(() => undefined);
    },
  );
  return s;
}

const ideasTitled = async (title: string) =>
  (await admin.from("ideas").select("id, client_key").eq("title", title).throwOnError()).data ?? [];
const commentsSaying = async (body: string) =>
  (await admin.from("comments").select("id, client_key").eq("body", body).throwOnError()).data ?? [];

test("Post idea: a late answer, then Post again: the text is kept, the words show, and the idea is stored once (task OSF4c)", async ({ page, baseURL }) => {
  test.setTimeout(90_000);
  await signIn(page, baseURL!, who.email("idea-late"), "E2E Late Idea");
  const title = `E2E late idea ${RUN}`;
  await page.goto("/ideas/new");
  await page.waitForLoadState("load");
  const s = await firstAnswer(page, "/ideas/new", "late");

  const form = page.locator("form.post-form");
  await page.getByLabel("Title").fill(title);
  await page.getByLabel("Details").fill("Typed once.");
  await form.getByRole("button", { name: "Post idea" }).click();
  await expect(form.getByRole("alert")).toHaveText(POST_NOT_SENT.idea, { timeout: 15_000 });
  await expect(page.getByLabel("Title")).toHaveValue(title);
  await expect(page.getByLabel("Details")).toHaveValue("Typed once.");
  await expect(form.getByRole("button", { name: "Post idea" })).toBeEnabled();
  expect(await ideasTitled(title)).toHaveLength(1);

  // The person does what the page invites: Post again. Then the first answer comes through.
  await form.getByRole("button", { name: "Post idea" }).click();
  s.release();
  await expect(page).toHaveURL(/\/ideas\/\d+$/, { timeout: 15_000 });
  const stored = await ideasTitled(title);
  expect(stored).toHaveLength(1);
  expect(stored[0]!.client_key).toMatch(/^[0-9a-f-]{36}$/);
  expect(page.url()).toMatch(new RegExp(`/ideas/${stored[0]!.id}$`));
  // Whatever happened to the second press, nothing more is stored.
  await page.waitForTimeout(2_000);
  expect(await ideasTitled(title)).toHaveLength(1);
});

test("Post idea: a broken connection keeps the text and says so; Post again lands on the idea, stored once (task OSF4c)", async ({ page, baseURL }) => {
  test.setTimeout(60_000);
  await signIn(page, baseURL!, who.email("idea-lost"), "E2E Lost Idea");
  const title = `E2E lost idea ${RUN}`;
  await page.goto("/ideas/new");
  await page.waitForLoadState("load");
  const s = await firstAnswer(page, "/ideas/new", "lost");

  const form = page.locator("form.post-form");
  await page.getByLabel("Title").fill(title);
  await page.getByLabel("Details").fill("Typed once, connection lost.");
  await form.getByRole("button", { name: "Post idea" }).click();
  await expect(form.getByRole("alert")).toHaveText(POST_NOT_SENT.idea, { timeout: 15_000 });
  await expect(page.getByLabel("Title")).toHaveValue(title);
  await expect(page.getByLabel("Details")).toHaveValue("Typed once, connection lost.");
  expect(await ideasTitled(title)).toHaveLength(1); // the server did store it

  await form.getByRole("button", { name: "Post idea" }).click();
  await expect(page).toHaveURL(/\/ideas\/\d+$/, { timeout: 15_000 });
  expect(s.posts).toBe(2);
  const stored = await ideasTitled(title);
  expect(stored).toHaveLength(1);
  expect(page.url()).toMatch(new RegExp(`/ideas/${stored[0]!.id}$`));
});

test("Post comment: a late answer, then Post again: the text is kept, the words show, and the comment is stored once (task OSF4c)", async ({ page, baseURL }) => {
  test.setTimeout(90_000);
  await signIn(page, baseURL!, who.email("comment-late"), "E2E Late Comment");
  const target = await ideaId("Tag notes by colour");
  const body = `E2E late comment ${RUN}`;
  await page.goto(`/ideas/${target}`);
  await page.waitForLoadState("load");
  const s = await firstAnswer(page, `/ideas/${target}`, "late");

  const form = page.locator("form.comment-form");
  const box = page.getByRole("textbox", { name: "Add a comment" });
  await box.fill(body);
  await form.getByRole("button", { name: "Post comment" }).click();
  await expect(form.getByRole("alert")).toHaveText(POST_NOT_SENT.comment, { timeout: 15_000 });
  await expect(box).toHaveValue(body);
  await expect(form.getByRole("button", { name: "Post comment" })).toBeEnabled();
  expect(await commentsSaying(body)).toHaveLength(1);

  // Post again, then the first answer comes through. The second POST reaches the database too, and is refused there as a duplicate.
  await form.getByRole("button", { name: "Post comment" }).click();
  s.release();
  await expect.poll(() => s.posts, { timeout: 15_000 }).toBe(2);
  await expect(page.getByRole("textbox", { name: "Add a comment" })).toHaveValue("", { timeout: 15_000 });
  await expect(form.getByRole("alert")).toHaveCount(0);
  await page.waitForTimeout(2_000);
  const stored = await commentsSaying(body);
  expect(stored).toHaveLength(1);
  expect(stored[0]!.client_key).toMatch(/^[0-9a-f-]{36}$/);
  await expect(page.getByText(body)).toHaveCount(1);

  // The next comment with the same words is a new comment, with a new key.
  // (The route lets every POST after the first through.)
  await page.getByRole("textbox", { name: "Add a comment" }).fill(body);
  await form.getByRole("button", { name: "Post comment" }).click();
  await expect.poll(async () => (await commentsSaying(body)).length, { timeout: 15_000 }).toBe(2);
  const both = await commentsSaying(body);
  expect(both[1]!.client_key).not.toBe(both[0]!.client_key);
});

test("Post comment: a broken connection keeps the text and says so; Post again stores it once (task OSF4c)", async ({ page, baseURL }) => {
  test.setTimeout(60_000);
  await signIn(page, baseURL!, who.email("comment-lost"), "E2E Lost Comment");
  const target = await ideaId("Tag notes by colour");
  const body = `E2E lost comment ${RUN}`;
  await page.goto(`/ideas/${target}`);
  await page.waitForLoadState("load");
  const s = await firstAnswer(page, `/ideas/${target}`, "lost");

  const form = page.locator("form.comment-form");
  const box = page.getByRole("textbox", { name: "Add a comment" });
  await box.fill(body);
  await form.getByRole("button", { name: "Post comment" }).click();
  await expect(form.getByRole("alert")).toHaveText(POST_NOT_SENT.comment, { timeout: 15_000 });
  await expect(box).toHaveValue(body);
  expect(await commentsSaying(body)).toHaveLength(1); // the server did store it

  await form.getByRole("button", { name: "Post comment" }).click();
  await expect(page.getByRole("textbox", { name: "Add a comment" })).toHaveValue("", { timeout: 15_000 });
  expect(s.posts).toBe(2);
  expect(await commentsSaying(body)).toHaveLength(1);
});
