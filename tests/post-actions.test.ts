// Task OSF4c: postIdea and addComment with the form's key. A duplicate of a
// stored post (23505 on the key's index) is a success: an idea goes to the
// stored idea's page, a comment is reported as posted. Every other error is
// reported as before, and a database without the column still gets the post.
import { beforeEach, describe, expect, it, vi } from "vitest";

type Answer = { data?: unknown; error: { code?: string; message?: string; details?: string } | null };
const inserts: { table: string; values: Record<string, unknown> }[] = [];
const lookups: { table: string; filters: [string, unknown][] }[] = [];
let answers: Answer[] = [];
let stored: { id: number } | null = null;

vi.mock("@/lib/supabase/server", () => ({
  createClient: async () => ({
    auth: { getUser: async () => ({ data: { user: { id: "u1" } } }) },
    from: (table: string) => ({
      insert: (values: Record<string, unknown>) => {
        inserts.push({ table, values });
        const answer = answers.shift() ?? { data: { id: 42 }, error: null };
        return Object.assign(Promise.resolve(answer), { select: () => ({ single: async () => answer }) });
      },
      select: () => {
        const filters: [string, unknown][] = [];
        const query = {
          eq: (column: string, value: unknown) => (filters.push([column, value]), query),
          maybeSingle: async () => (lookups.push({ table, filters }), { data: stored, error: null }),
        };
        return query;
      },
    }),
  }),
}));
vi.mock("@/lib/supabase/data", () => ({
  getBoard: async () => ({ id: "b1" }),
  getSimilarIdeas: vi.fn(),
  getViewer: vi.fn(),
}));
vi.mock("next/navigation", () => ({
  redirect: (to: string) => {
    throw new Error(`redirect:${to}`);
  },
}));
vi.mock("next/cache", () => ({ revalidatePath: () => undefined }));

const { postIdea } = await import("../app/ideas/new/actions");
const { addComment } = await import("../app/ideas/[id]/actions");

const KEY = "0f8fad5b-d9cb-469f-a165-70867728950e";
const NO_COLUMN = (table: string) => ({ code: "PGRST204", message: `Could not find the 'client_key' column of '${table}' in the schema cache` });
const duplicate = (index: string) => ({ code: "23505", message: `duplicate key value violates unique constraint "${index}"` });

function form(fields: Record<string, string>): FormData {
  const f = new FormData();
  for (const [k, v] of Object.entries(fields)) f.set(k, v);
  return f;
}
const ideaForm = (key?: string) => form({ title: "Sync notes", body: "Between laptops.", ...(key ? { client_key: key } : {}) });
const commentForm = (key?: string) => form({ idea_id: "7", body: "Same here.", ...(key ? { client_key: key } : {}) });

beforeEach(() => {
  inserts.length = 0;
  lookups.length = 0;
  answers = [];
  stored = null;
});

describe("postIdea with the form's key (task OSF4c)", () => {
  it("sends the key with the idea and goes to its page", async () => {
    await expect(postIdea({ status: "idle" }, ideaForm(KEY))).rejects.toThrow("redirect:/ideas/42");
    expect(inserts).toEqual([{ table: "ideas", values: { board_id: "b1", title: "Sync notes", body: "Between laptops.", client_key: KEY } }]);
  });

  it("treats a duplicate of a stored idea (23505 on the key's index) as posted, and goes to the stored idea", async () => {
    answers = [{ data: null, error: duplicate("ideas_author_client_key_idx") }];
    stored = { id: 17 };
    await expect(postIdea({ status: "idle" }, ideaForm(KEY))).rejects.toThrow("redirect:/ideas/17");
    expect(inserts).toHaveLength(1);
    expect(lookups).toEqual([{ table: "ideas", filters: [["author_id", "u1"], ["client_key", KEY]] }]);
  });

  it("goes to the board when the stored idea cannot be read (hidden in the meantime)", async () => {
    answers = [{ data: null, error: duplicate("ideas_author_client_key_idx") }];
    await expect(postIdea({ status: "idle" }, ideaForm(KEY))).rejects.toThrow(/^redirect:\/$/);
  });

  it("reports any other unique violation, a duplicate without a key, and other errors as before", async () => {
    answers = [{ data: null, error: duplicate("something_else") }];
    expect(await postIdea({ status: "idle" }, ideaForm(KEY))).toMatchObject({ status: "error", message: "Posting your idea did not work. Reload the page and try again." });
    answers = [{ data: null, error: duplicate("ideas_author_client_key_idx") }];
    expect(await postIdea({ status: "idle" }, ideaForm())).toMatchObject({ status: "error", title: "Sync notes", body: "Between laptops." });
    answers = [{ data: null, error: { code: "P0001", message: "You are posting quickly. Try again in a few minutes.", details: "rate_limit:idea" } }];
    expect(await postIdea({ status: "idle" }, ideaForm(KEY))).toMatchObject({ status: "error", message: "You are posting quickly. Try again in a few minutes." });
  });

  it("without a key, posts as before OSF4c", async () => {
    await expect(postIdea({ status: "idle" }, ideaForm())).rejects.toThrow("redirect:/ideas/42");
    expect(inserts).toEqual([{ table: "ideas", values: { board_id: "b1", title: "Sync notes", body: "Between laptops." } }]);
  });

  it("ignores a key that is not a UUID", async () => {
    await expect(postIdea({ status: "idle" }, ideaForm("not-a-key"))).rejects.toThrow("redirect:/ideas/42");
    expect(inserts[0]!.values).not.toHaveProperty("client_key");
  });

  it("on a database without the column (migration not applied yet), posts again without the key", async () => {
    answers = [{ data: null, error: NO_COLUMN("ideas") }, { data: { id: 43 }, error: null }];
    await expect(postIdea({ status: "idle" }, ideaForm(KEY))).rejects.toThrow("redirect:/ideas/43");
    expect(inserts.map((i) => i.values)).toEqual([
      { board_id: "b1", title: "Sync notes", body: "Between laptops.", client_key: KEY },
      { board_id: "b1", title: "Sync notes", body: "Between laptops." },
    ]);
  });
});

describe("addComment with the form's key (task OSF4c)", () => {
  it("sends the key with the comment", async () => {
    expect(await addComment({ status: "idle" }, commentForm(KEY))).toMatchObject({ status: "posted" });
    expect(inserts).toEqual([{ table: "comments", values: { idea_id: 7, body: "Same here.", client_key: KEY } }]);
  });

  it("treats a duplicate of a stored comment (23505 on the key's index) as posted", async () => {
    answers = [{ error: duplicate("comments_author_client_key_idx") }];
    expect(await addComment({ status: "idle" }, commentForm(KEY))).toMatchObject({ status: "posted" });
    expect(inserts).toHaveLength(1);
  });

  it("reports any other unique violation, a duplicate without a key, and other errors as before, keeping the text", async () => {
    answers = [{ error: duplicate("something_else") }];
    expect(await addComment({ status: "idle" }, commentForm(KEY))).toEqual({
      status: "error",
      message: "Posting your comment did not work. Reload the page and try again.",
      body: "Same here.",
    });
    answers = [{ error: duplicate("comments_author_client_key_idx") }];
    expect(await addComment({ status: "idle" }, commentForm())).toMatchObject({ status: "error", body: "Same here." });
  });

  it("without a key, posts as before OSF4c", async () => {
    expect(await addComment({ status: "idle" }, commentForm())).toMatchObject({ status: "posted" });
    expect(inserts).toEqual([{ table: "comments", values: { idea_id: 7, body: "Same here." } }]);
  });

  it("on a database without the column (migration not applied yet), posts again without the key", async () => {
    answers = [{ error: NO_COLUMN("comments") }, { error: null }];
    expect(await addComment({ status: "idle" }, commentForm(KEY))).toMatchObject({ status: "posted" });
    expect(inserts.map((i) => i.values)).toEqual([
      { idea_id: 7, body: "Same here.", client_key: KEY },
      { idea_id: 7, body: "Same here." },
    ]);
  });
});
