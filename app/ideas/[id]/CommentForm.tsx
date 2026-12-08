"use client";
import { unstable_rethrow } from "next/navigation";
import { useActionState, useRef } from "react";
import { LIMITS, POST_NOT_SENT } from "@/lib/feedbox";
import { keyFor, useAnswerTimeLimit } from "@/components/useAnswerTimeLimit";
import { addComment, type CommentState } from "./actions";

/**
 * The comment box for a signed-in person (Idea.dc.html).
 *
 * Task OSF4c, as the contact form: a comment with no answer within the time
 * limit (about 10 s), or whose request failed (a broken connection), says so
 * in words, keeps the text and makes Post comment usable again. Each comment
 * carries a key made when the button is pressed, the same for every retry of
 * the same text, so the database stores it once.
 */
export function CommentForm({ ideaId }: { ideaId: number }) {
  const [state, action, pending] = useActionState<CommentState, FormData>(commentOrKeep, { status: "idle" });
  const { late, started } = useAnswerTimeLimit(pending);
  const keyField = useRef<HTMLInputElement>(null);
  const sentWith = useRef<{ text: string; key: string; round: string } | null>(null);
  // After a successful post the form is drawn again (key), so the box is empty,
  // and the next comment gets a new key even if its text is the same.
  const key = state.status === "posted" ? `posted-${state.at}` : "form";
  return (
    <form
      key={key}
      action={action}
      onSubmit={(e) => {
        const body = (e.currentTarget.elements.namedItem("body") as HTMLTextAreaElement | null)?.value ?? "";
        sentWith.current = { ...keyFor(sentWith.current?.round === key ? sentWith.current : null, body), round: key };
        if (keyField.current) keyField.current.value = sentWith.current.key;
        started();
      }}
      className="comment-form"
    >
      <input type="hidden" name="idea_id" value={ideaId} />
      <input ref={keyField} type="hidden" name="client_key" defaultValue="" />
      <label htmlFor="comment-body" className="label">
        Add a comment
      </label>
      <textarea
        id="comment-body"
        name="body"
        rows={3}
        required
        maxLength={LIMITS.commentMax}
        placeholder="What would help here?"
        className="textarea"
        defaultValue={state.status === "error" ? state.body : ""}
      />
      {late ? (
        <p className="alert" role="alert">
          {POST_NOT_SENT.comment}
        </p>
      ) : (
        state.status === "error" && (
          <p className="alert" role="alert">
            {state.message}
          </p>
        )
      )}
      <div>
        <button type="submit" className="btn btn-primary" disabled={pending && !late}>
          Post comment
        </button>
      </div>
    </form>
  );
}

/** addComment, with a failed request (for example a broken connection) caught, so the text stays in the box (task OSF4c). */
async function commentOrKeep(prev: CommentState, form: FormData): Promise<CommentState> {
  try {
    return await addComment(prev, form);
  } catch (e) {
    unstable_rethrow(e);
    return { status: "error", message: POST_NOT_SENT.comment, body: String(form.get("body") ?? "") };
  }
}
