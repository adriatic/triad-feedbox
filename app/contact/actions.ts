"use server";
import { getBoard } from "@/lib/supabase/data";
import { messageKey, sendMessage } from "@/lib/messages/data";

export type ContactState = { status: "idle" } | { status: "sent"; at: number } | { status: "error"; message: string; body: string };

/**
 * "Send message" on /contact (task CT1). The database decides who may send
 * (a signed-in person with a display name, as themselves) and refuses a sixth
 * message in an hour; every refusal is shown in words.
 */
export async function sendToOwner(_prev: ContactState, form: FormData): Promise<ContactState> {
  const raw = String(form.get("body") ?? "");
  const board = await getBoard();
  if (!board) return { status: "error", message: "This board does not exist.", body: raw };
  // Task OSF3: the form's key for this message, so that a retry is stored once.
  const result = await sendMessage(board.id, raw, messageKey(form.get("client_key")));
  if (!result.ok) return { status: "error", message: result.reason, body: raw };
  return { status: "sent", at: Date.now() };
}
