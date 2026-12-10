"use server";
import { revalidatePath } from "next/cache";
import { editRefusalMessage, validateBody, validateTitle } from "@/lib/feedbox";
import { createClient } from "@/lib/supabase/server";

export type EditState =
  | { status: "idle" }
  | { status: "saved"; at: number }
  | { status: "error"; message: string; title: string; body: string };

/**
 * "Save" on an idea's page (task EDIT1): the title and details, checked with
 * the same limits as posting, then written by the database function
 * edit_idea, which decides who may edit (an owner always, the author only
 * while the idea is Open). The same text again changes nothing, so a retry
 * after the time limit does no harm.
 */
export async function editIdea(_prev: EditState, form: FormData): Promise<EditState> {
  const ideaId = Number(form.get("idea_id"));
  const rawTitle = String(form.get("title") ?? "");
  const rawBody = String(form.get("body") ?? "");
  const back = (message: string): EditState => ({ status: "error", message, title: rawTitle, body: rawBody });
  if (!Number.isSafeInteger(ideaId) || ideaId < 1) return back("This idea no longer exists.");
  const title = validateTitle(rawTitle);
  if (!title.ok) return back(title.reason);
  const body = validateBody(rawBody);
  if (!body.ok) return back(body.reason);

  const supabase = await createClient();
  const { data } = await supabase.auth.getUser();
  if (!data.user) return back("Your session has ended. Sign in again to edit.");
  const { error } = await supabase.rpc("edit_idea", { p_idea_id: ideaId, p_title: title.value, p_body: body.value });
  if (error) return back(editRefusalMessage(error));
  revalidatePath(`/ideas/${ideaId}`);
  revalidatePath("/");
  return { status: "saved", at: Date.now() };
}
