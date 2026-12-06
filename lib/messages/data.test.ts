// Task OSF3: sendMessage with the form's key. A duplicate of a stored message
// (23505 on messages_author_client_key_idx) is reported as sent; every other
// error as before; and a database without the column still gets the message.
import { beforeEach, describe, expect, it, vi } from "vitest";

type Answer = { error: { code?: string; message?: string; details?: string } | null };
const inserts: Record<string, unknown>[] = [];
let answers: Answer[] = [];

vi.mock("@/lib/supabase/server", () => ({
  createClient: async () => ({
    auth: { getUser: async () => ({ data: { user: { id: "u1" } } }) },
    from: (table: string) => ({
      insert: async (row: Record<string, unknown>) => {
        expect(table).toBe("messages");
        inserts.push(row);
        return answers.shift() ?? { error: null };
      },
    }),
  }),
}));

const { alreadyStored, messageKey, RATE_LIMITED, sendMessage } = await import("./data");

const KEY = "0f8fad5b-d9cb-469f-a165-70867728950e";
const DUPLICATE = { code: "23505", message: 'duplicate key value violates unique constraint "messages_author_client_key_idx"' };
const NO_COLUMN = { code: "PGRST204", message: "Could not find the 'client_key' column of 'messages' in the schema cache" };

beforeEach(() => {
  inserts.length = 0;
  answers = [];
});

describe("sendMessage with the form's key (task OSF3)", () => {
  it("sends the key with the message", async () => {
    expect(await sendMessage("b1", "Hello owner", KEY)).toEqual({ ok: true });
    expect(inserts).toEqual([{ board_id: "b1", body: "Hello owner", client_key: KEY }]);
  });

  it("reports a duplicate of a stored message (23505 on the key's index) as sent", async () => {
    answers = [{ error: DUPLICATE }];
    expect(await sendMessage("b1", "Hello owner", KEY)).toEqual({ ok: true });
    expect(inserts).toHaveLength(1);
  });

  it("reports any other unique violation, and a duplicate without a key, as before", async () => {
    answers = [{ error: { code: "23505", message: 'duplicate key value violates unique constraint "something_else"' } }];
    expect((await sendMessage("b1", "Hello owner", KEY)).ok).toBe(false);
    answers = [{ error: DUPLICATE }];
    expect((await sendMessage("b1", "Hello owner", null)).ok).toBe(false);
  });

  it("reports the rate limit and other errors in words, as before", async () => {
    answers = [{ error: { code: "P0001", message: RATE_LIMITED, details: "rate_limit:message" } }];
    expect(await sendMessage("b1", "Hello owner", KEY)).toEqual({ ok: false, reason: RATE_LIMITED });
    answers = [{ error: { code: "42501", message: "new row violates row-level security policy" } }];
    expect(await sendMessage("b1", "Hello owner", KEY)).toEqual({
      ok: false,
      reason: "Sending your message did not work. Reload the page and try again.",
    });
  });

  it("without a key, sends the message as before OSF3", async () => {
    expect(await sendMessage("b1", "Hello owner")).toEqual({ ok: true });
    expect(inserts).toEqual([{ board_id: "b1", body: "Hello owner" }]);
  });

  it("on a database without the column (migration not applied yet), sends again without the key", async () => {
    answers = [{ error: NO_COLUMN }, { error: null }];
    expect(await sendMessage("b1", "Hello owner", KEY)).toEqual({ ok: true });
    expect(inserts).toEqual([
      { board_id: "b1", body: "Hello owner", client_key: KEY },
      { board_id: "b1", body: "Hello owner" },
    ]);
  });

  it("refuses a text that breaks the rules before asking the database", async () => {
    expect((await sendMessage("b1", "   ", KEY)).ok).toBe(false);
    expect(inserts).toHaveLength(0);
  });
});

describe("messageKey and alreadyStored", () => {
  it("accepts a UUID only", () => {
    expect(messageKey(KEY)).toBe(KEY);
    expect(messageKey(KEY.toUpperCase())).toBe(KEY);
    for (const bad of [null, undefined, "", "not-a-key", `${KEY}x`, 42]) expect(messageKey(bad)).toBeNull();
  });

  it("knows the key's index by name", () => {
    expect(alreadyStored(DUPLICATE)).toBe(true);
    expect(alreadyStored({ code: "23505", details: "Key (author_id, client_key)=(…) already exists. messages_author_client_key_idx" })).toBe(true);
    expect(alreadyStored({ code: "23505", message: "other_idx" })).toBe(false);
    expect(alreadyStored({ code: "P0001", message: "messages_author_client_key_idx" })).toBe(false);
  });
});
