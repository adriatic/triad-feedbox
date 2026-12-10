// Task EDIT1: the Edit idea form's server action. It checks the limits before
// the database, sends only the title and details to edit_idea, reports
// refusals in words with the text kept, and saving the same text twice is
// harmless (the database keeps the first edit time).
import { beforeEach, describe, expect, it, vi } from "vitest";

type Answer = { data?: unknown; error: { code?: string; message?: string; details?: string } | null };
const calls: { fn: string; args: Record<string, unknown> }[] = [];
let answers: Answer[] = [];
let signedIn = true;

vi.mock("@/lib/supabase/server", () => ({
  createClient: async () => ({
    auth: { getUser: async () => ({ data: { user: signedIn ? { id: "u1" } : null } }) },
    rpc: async (fn: string, args: Record<string, unknown>) => {
      calls.push({ fn, args });
      return answers.shift() ?? { data: "2026-12-09T18:00:00Z", error: null };
    },
  }),
}));
const revalidated: string[] = [];
vi.mock("next/cache", () => ({ revalidatePath: (p: string) => void revalidated.push(p) }));

const { editIdea } = await import("../app/ideas/[id]/edit-actions");
const { editRefusalMessage } = await import("@/lib/feedbox");

function form(fields: Record<string, string>): FormData {
  const f = new FormData();
  for (const [k, v] of Object.entries(fields)) f.set(k, v);
  return f;
}
const editForm = (over: Record<string, string> = {}) => form({ idea_id: "7", title: "  Sync   notes ", body: "Between laptops.", ...over });

beforeEach(() => {
  calls.length = 0;
  revalidated.length = 0;
  answers = [];
  signedIn = true;
});

describe("editIdea (task EDIT1)", () => {
  it("sends only the idea, the cleaned title and the details to edit_idea, and reports saved", async () => {
    const state = await editIdea({ status: "idle" }, editForm());
    expect(state.status).toBe("saved");
    expect(calls).toEqual([{ fn: "edit_idea", args: { p_idea_id: 7, p_title: "Sync notes", p_body: "Between laptops." } }]);
    expect(revalidated).toEqual(["/ideas/7", "/"]);
  });

  it("saving the same text twice sends the same call twice; both are saved (the database changes nothing the second time)", async () => {
    const first = await editIdea({ status: "idle" }, editForm());
    const second = await editIdea(first, editForm());
    expect([first.status, second.status]).toEqual(["saved", "saved"]);
    expect(calls[0]).toEqual(calls[1]);
  });

  it.each([
    [{ title: "abc" }, "The title needs at least 4 characters."],
    [{ title: "x".repeat(121) }, "The title can have at most 120 characters (now 121)."],
    [{ body: "d".repeat(4001) }, "The details can have at most 4000 characters (now 4001)."],
    [{ idea_id: "x" }, "This idea no longer exists."],
  ])("refuses %o before the database, with the text kept", async (over, message) => {
    const f = editForm(over);
    const state = await editIdea({ status: "idle" }, f);
    expect(state).toEqual({ status: "error", message, title: String(f.get("title")), body: String(f.get("body")) });
    expect(calls).toEqual([]);
  });

  it("asks a person whose session has ended to sign in again, with the text kept", async () => {
    signedIn = false;
    const state = await editIdea({ status: "idle" }, editForm());
    expect(state).toMatchObject({ status: "error", message: "Your session has ended. Sign in again to edit.", title: "  Sync   notes " });
    expect(calls).toEqual([]);
  });

  it.each([
    ["42501", "This idea is no longer Open, so only an owner can edit it now."],
    ["42501", "Only the idea's author or an owner of this board can edit it."],
    ["P0002", "This idea no longer exists."],
    ["23514", "The title needs at least 4 characters."],
  ])("shows the database's refusal %s in its own words, with the text kept", async (code, message) => {
    answers = [{ data: null, error: { code, message } }];
    const state = await editIdea({ status: "idle" }, editForm());
    expect(state).toEqual({ status: "error", message, title: "  Sync   notes ", body: "Between laptops." });
    expect(revalidated).toEqual([]);
  });
});

describe("editRefusalMessage (task EDIT1)", () => {
  it("says editing is not available when the database has no edit_idea yet", () => {
    expect(editRefusalMessage({ code: "PGRST202", message: "Could not find the function public.edit_idea" })).toBe(
      "Editing ideas is not available on this board yet.",
    );
  });
  it("words any other error like the other forms, without the database's text", () => {
    const m = editRefusalMessage({ code: "08006", message: "connection failure" });
    expect(m).toMatch(/^Saving your changes/);
    expect(m).not.toContain("connection failure");
  });
});
