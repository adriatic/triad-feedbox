import { cache } from "react";
import { createClient } from "@/lib/supabase/server";
import { changeMarker, type MarkerComment, type MarkerIdea, type MarkerMessage } from "./marker";

/**
 * Live updates on the server (task LU1): reads the rows the change marker is
 * made of, with the owner's own session (row-level security decides, as for
 * every other read; the browser never calls Supabase). Only reads, so it never
 * counts against the posting rate limits, which count inserted rows.
 *
 * Every read is paged by id, because the Data API returns at most 1000 rows
 * per request: a board with more comments must not leave changes unseen.
 */
export const PAGE_SIZE = 1000;

type Page<T> = { data: T[] | null; error: { code?: string | null; message: string } | null };

/** All rows of a query, page by page, until a page comes back short. */
export async function readAll<T>(page: (from: number, to: number) => PromiseLike<Page<T>>, what: string): Promise<T[]> {
  const rows: T[] = [];
  for (let from = 0; ; from += PAGE_SIZE) {
    const { data, error } = await page(from, from + PAGE_SIZE - 1);
    if (error) throw new Error(`Could not read the ${what} for the change marker (${error.code ?? "no code"} ${error.message}).`);
    rows.push(...(data ?? []));
    if (!data || data.length < PAGE_SIZE) return rows;
  }
}

/** The board's change marker, for an owner of the board (the caller checks that first). */
export async function boardChangeMarker(boardId: string): Promise<string> {
  const supabase = await createClient();
  const [ideas, comments, messages] = await Promise.all([
    readAll<MarkerIdea>(
      (from, to) =>
        supabase
          .from("ideas")
          .select("id, status, vote_count, comment_count, merged_into_id, hidden_at, updated_at")
          .eq("board_id", boardId)
          .order("id")
          .range(from, to),
      "ideas",
    ),
    readAll<MarkerComment>(
      (from, to) =>
        supabase
          .from("comments")
          .select("id, idea_id, hidden_at, ideas!comments_idea_id_fkey!inner(board_id)")
          .eq("ideas.board_id", boardId)
          .order("id")
          .range(from, to),
      "comments",
    ),
    readAll<MarkerMessage>(
      (from, to) => supabase.from("messages").select("id, read_at").eq("board_id", boardId).order("id").range(from, to),
      "messages",
    ),
  ]);
  return changeMarker({ ideas, comments, messages });
}

/**
 * The marker at the moment a page is drawn (task LU2), for an owner of the
 * board (the caller checks that first). The layout and the page ask for it
 * before they read anything else they show, and React's cache reads it once
 * per request, so the page is never older than this marker. The page's
 * LiveUpdates compares the first answer of GET /api/changes with it, so a
 * change made after the page was drawn and before that first answer shows at
 * once. When it cannot be read, null: the page is still drawn, and its first
 * answer is only remembered (as before task LU2).
 */
export const drawnMarker = cache(async (boardId: string): Promise<string | null> => {
  try {
    return await boardChangeMarker(boardId);
  } catch (e) {
    console.error(`Feedbox: ${e instanceof Error ? e.message : String(e)}`);
    return null;
  }
});
