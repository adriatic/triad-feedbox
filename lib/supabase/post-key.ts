import type { SupabaseClient } from "@supabase/supabase-js";
import type { Database } from "./database.types";

/**
 * Posting an idea or a comment with the form's key (task OSF4c, as task OSF3
 * did for messages). The form makes a key when the button is pressed and sends
 * the same key for every retry of the same text. The database stores a key
 * only once per person (supabase/migrations/20261208120000_post_key.sql), so
 * a retry of a post that did arrive is refused there as a duplicate, and is
 * reported here as posted.
 *
 * Before the migration is applied on a project, PostgREST does not know the
 * column client_key (PGRST204); the row is then posted again without the key,
 * as before OSF4c. So the app works before and after the migration.
 */

type Client = SupabaseClient<Database>;

/** What the database said when it refused (PostgREST error fields). */
export interface PostError {
  code?: string | null;
  message?: string | null;
  details?: string | null;
}

export const IDEA_KEY_INDEX = "ideas_author_client_key_idx";
export const COMMENT_KEY_INDEX = "comments_author_client_key_idx";

/** A key the form made for one post: a UUID, or nothing. */
export function postKey(raw: unknown): string | null {
  return typeof raw === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(raw) ? raw.toLowerCase() : null;
}

/** The database already holds this person's post with this key: a retry of a post that did arrive. */
export function isStoredTwice(error: PostError, index: string): boolean {
  return error.code === "23505" && `${error.message ?? ""} ${error.details ?? ""}`.includes(index);
}

/** PostgREST does not know the column client_key: the database is older than the OSF4c migration. */
export function keyColumnMissing(error: PostError): boolean {
  return error.code === "PGRST204" && (error.message ?? "").includes("client_key");
}

export type IdeaPosted = { ok: true; id: number | null } | { ok: false; error: PostError };

/**
 * Insert an idea as the signed-in person. On a duplicate key, the idea that is
 * already stored is looked up by the key, so the person lands on it; if it
 * cannot be read (hidden by an owner in the meantime), `id` is null.
 */
export async function insertIdea(
  supabase: Client,
  authorId: string,
  row: { board_id: string; title: string; body: string },
  key: string | null,
): Promise<IdeaPosted> {
  const insert = (values: typeof row & { client_key?: string }) => supabase.from("ideas").insert(values).select("id").single();
  let { data, error } = key ? await insert({ ...row, client_key: key }) : await insert(row);
  if (error && key && keyColumnMissing(error)) ({ data, error } = await insert(row));
  if (error && key && isStoredTwice(error, IDEA_KEY_INDEX)) {
    const { data: stored } = await supabase.from("ideas").select("id").eq("author_id", authorId).eq("client_key", key).maybeSingle();
    return { ok: true, id: stored?.id ?? null };
  }
  if (error || !data) return { ok: false, error: error ?? { message: "no row" } };
  return { ok: true, id: data.id };
}

/** Insert a comment as the signed-in person; a duplicate key is a comment already stored. */
export async function insertComment(
  supabase: Client,
  row: { idea_id: number; body: string },
  key: string | null,
): Promise<{ ok: true } | { ok: false; error: PostError }> {
  let { error } = key
    ? await supabase.from("comments").insert({ ...row, client_key: key })
    : await supabase.from("comments").insert(row);
  if (error && key && keyColumnMissing(error)) ({ error } = await supabase.from("comments").insert(row));
  if (error && key && isStoredTwice(error, COMMENT_KEY_INDEX)) return { ok: true };
  if (error) return { ok: false, error };
  return { ok: true };
}
