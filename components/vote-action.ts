"use server";
import { redirect } from "next/navigation";
import { safeNextPath } from "@/lib/feedbox";
import { setMyVote, type VoteResult } from "@/lib/supabase/data";

/**
 * The vote button's server action (task F5b). Votes go through the server,
 * with the person's session cookies and the publishable key, like posting an
 * idea or a comment, so the browser never calls Supabase itself.
 */
export async function vote(ideaId: number, want: boolean): Promise<VoteResult> {
  return setMyVote(ideaId, want);
}

/**
 * The same vote, sent by the browser's own form post (task MW1c): a click on
 * the vote button before the page's scripts have started. After the page has
 * started, the button calls `vote` instead and this is never used. The person
 * is sent back to the page they were on (`back`, a path on this site only),
 * to the idea's row, which now shows the true count. A refusal has no words
 * here (there is no page state to show it in); the count then shows that the
 * vote did not count.
 */
export async function voteFromForm(form: FormData): Promise<never> {
  const ideaId = Number(form.get("idea"));
  const want = form.get("want") === "vote";
  await setMyVote(ideaId, want);
  const back = safeNextPath(String(form.get("back") ?? ""), "/").split("#")[0]!;
  redirect(`${back}#idea-${Number.isSafeInteger(ideaId) ? ideaId : 0}`);
}
