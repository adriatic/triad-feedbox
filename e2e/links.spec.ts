// Task LINK2: a web address in an idea's details and in a comment is shown as a
// link that opens in a new tab, against LOCAL Supabase (Lumen seed). A
// javascript: address and HTML stay plain text. Posted through the real forms;
// the test person goes at the end, and their idea and comment with them.
import { people, signIn } from "./helpers";
import { expect, test } from "./fixtures";

const who = people("links");
const RUN = `${Date.now()}`;
const GUIDE = "https://github.com/adriatic/triad-feedbox/blob/main/docs/USER-GUIDE.md";
const IN_COMMENT = `https://example.com/links/${RUN}?a=1&b=(2)`;
const REL = "noopener noreferrer nofollow ugc";

test.afterAll(async () => {
  await who.cleanUp();
});

test("A web address in an idea's details and in a comment is a link; javascript: and HTML stay text (task LINK2)", async ({ page, baseURL }) => {
  test.setTimeout(90_000);
  await signIn(page, baseURL!, who.email("poster"), "E2E Links");
  const title = `E2E links idea ${RUN}`;
  await page.goto("/ideas/new");
  await page.waitForLoadState("load");
  const form = page.locator("form.post-form");
  await page.getByLabel("Title").fill(title);
  await page.getByLabel("Details").fill(`The guide is at ${GUIDE}.\nNot a link: javascript:alert(1) and <b>bold</b>`);
  await form.getByRole("button", { name: "Post idea" }).click();
  await expect(page).toHaveURL(/\/ideas\/\d+$/, { timeout: 15_000 });

  const details = page.locator(".idea-body");
  const link = details.getByRole("link", { name: GUIDE });
  await expect(link).toHaveAttribute("href", GUIDE);
  await expect(link).toHaveAttribute("target", "_blank");
  await expect(link).toHaveAttribute("rel", REL);
  // The full stop after the address is text; the rest is shown as typed, line break included.
  await expect(details).toContainText(`The guide is at ${GUIDE}.`);
  await expect(details).toContainText("Not a link: javascript:alert(1) and <b>bold</b>");
  await expect(details.getByRole("link")).toHaveCount(1);
  await expect(details.locator("b")).toHaveCount(0);
  expect(await details.locator("p").first().innerText()).toBe(`The guide is at ${GUIDE}.\nNot a link: javascript:alert(1) and <b>bold</b>`);

  await page.getByLabel("Add a comment").fill(`Example (${IN_COMMENT}), and www.example.com stays text.`);
  await page.getByRole("button", { name: "Post comment" }).click();
  const comment = page.getByTestId("comment").filter({ hasText: IN_COMMENT });
  await expect(comment).toHaveCount(1, { timeout: 15_000 });
  const commentLink = comment.getByRole("link", { name: IN_COMMENT });
  await expect(commentLink).toHaveAttribute("href", IN_COMMENT);
  await expect(commentLink).toHaveAttribute("target", "_blank");
  await expect(commentLink).toHaveAttribute("rel", REL);
  await expect(comment.getByRole("link")).toHaveCount(1);
  await expect(comment).toContainText(`Example (${IN_COMMENT}), and www.example.com stays text.`);

  // On the board, the first line of the details shows the address as a link too.
  await page.goto(`/?q=${encodeURIComponent(title)}`);
  const card = page.locator("li").filter({ has: page.getByRole("link", { name: title }) });
  const cardLink = card.locator(".idea-desc").getByRole("link", { name: GUIDE });
  await expect(cardLink).toHaveAttribute("href", GUIDE);
  await expect(cardLink).toHaveAttribute("rel", REL);
});
