import { createHash } from "node:crypto";

/**
 * The change marker of one board (task LU1): a short fingerprint of
 * everything an owner's board page, Messages page and header count are made
 * from. The server computes it from the rows the owner may read; the browser
 * only compares it with the last one it got.
 *
 * Why it also catches removals: it is not a "latest change" time, which a
 * removed row cannot move. It is a fingerprint of the whole current set of
 * rows. A row that goes away (a comment or message removed with its author,
 * an idea removed) takes its line out of the set; a vote taken back lowers
 * the idea's vote_count, which the database keeps in step on every insert and
 * delete of a vote (trigger votes_after_change). Either way the fingerprint
 * changes.
 *
 * What it does not see: one person's vote taken back and another person's
 * vote added on the same idea between two requests. The owner may not read
 * other people's votes (policy votes_read_own), and the count, which is all
 * the pages show, is the same before and after, so there is nothing to show.
 */

export interface MarkerIdea {
  id: number;
  status: string;
  vote_count: number;
  comment_count: number;
  merged_into_id: number | null;
  hidden_at: string | null;
  /** Follows changes of title, body, status, merge and hiding (trigger ideas_before_update). */
  updated_at: string;
}

export interface MarkerComment {
  id: number;
  /** Changes when a merge moves the comment. */
  idea_id: number;
  hidden_at: string | null;
}

export interface MarkerMessage {
  id: number;
  read_at: string | null;
}

export interface MarkerRows {
  ideas: readonly MarkerIdea[];
  comments: readonly MarkerComment[];
  messages: readonly MarkerMessage[];
}

const byId = <T extends { id: number }>(rows: readonly T[]): T[] => [...rows].sort((a, b) => a.id - b.id);

/** The lines the fingerprint is taken of, one per row, in a fixed order. */
export function markerLines(rows: MarkerRows): string[] {
  return [
    ...byId(rows.ideas).map(
      (i) => `i ${i.id} ${i.status} ${i.vote_count} ${i.comment_count} ${i.merged_into_id ?? "-"} ${i.hidden_at ?? "-"} ${i.updated_at}`,
    ),
    ...byId(rows.comments).map((c) => `c ${c.id} ${c.idea_id} ${c.hidden_at ?? "-"}`),
    ...byId(rows.messages).map((m) => `m ${m.id} ${m.read_at ?? "-"}`),
  ];
}

/** The marker: sha256 of the lines, as 64 hexadecimal characters. It says nothing about the content. */
export function changeMarker(rows: MarkerRows): string {
  return createHash("sha256").update(markerLines(rows).join("\n")).digest("hex");
}
