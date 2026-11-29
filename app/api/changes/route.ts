import { NextResponse } from "next/server";
import { boardChangeMarker } from "@/lib/live/data";
import { CHANGES_REFUSALS } from "@/lib/live/words";
import { getBoard, getViewer } from "@/lib/supabase/data";

/**
 * GET /api/changes (task LU1): the change marker of this deployment's board,
 * for its owners only. The owner's board page, Messages page and header ask
 * for it every 5 seconds while the tab is visible, and refresh when it
 * changes. It returns only the marker, never content: {"marker": "<64 hex>"}.
 *
 * Anyone else is refused in words: a visitor with 401, a signed-in person who
 * is not an owner with 403. It only reads, so it never counts against the
 * posting rate limits.
 */
export const dynamic = "force-dynamic";

const NO_STORE = { "Cache-Control": "no-store" };

const REFUSALS = CHANGES_REFUSALS;

function refuse(status: number, error: string) {
  return NextResponse.json({ error }, { status, headers: NO_STORE });
}

export async function GET() {
  const board = await getBoard();
  if (!board) return refuse(404, REFUSALS.noBoard);
  const viewer = await getViewer(board.id);
  if (viewer.role === "visitor") return refuse(401, REFUSALS.visitor);
  if (viewer.role !== "owner") return refuse(403, REFUSALS.notOwner);
  try {
    const marker = await boardChangeMarker(board.id);
    return NextResponse.json({ marker }, { headers: NO_STORE });
  } catch (e) {
    console.error(`Feedbox: ${e instanceof Error ? e.message : String(e)}`);
    return refuse(500, REFUSALS.failed);
  }
}
