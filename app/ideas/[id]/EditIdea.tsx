"use client";
import { unstable_rethrow } from "next/navigation";
import { useActionState, useState } from "react";
import { EDIT_NOT_SAVED, LIMITS } from "@/lib/feedbox";
import { useAnswerTimeLimit } from "@/components/useAnswerTimeLimit";
import { editIdea, type EditState } from "./edit-actions";

/**
 * Edit idea (task EDIT1): a button that opens the title and details in their
 * boxes, prefilled, with Save and Cancel. Shown only to a viewer who may edit
 * (canEditIdea); the database decides again. Like the other forms (task
 * OSF4c): after 10 seconds without an answer, or when the request fails, the
 * form says so, keeps the text and lets the person save again; saving the
 * same text twice changes nothing.
 */
export function EditIdea({ ideaId, title, body }: { ideaId: number; title: string; body: string }) {
  const [open, setOpen] = useState(false);
  const [round, setRound] = useState(0);
  const [state, action, pending] = useActionState<EditState, FormData>(editOrKeep, { status: "idle" });
  const { late, started } = useAnswerTimeLimit(pending);
  const [closedFor, setClosedFor] = useState<number | null>(null);

  // A save that worked closes the form; the page then shows the new text.
  // Adjusted during render, React's pattern for state that follows an answer.
  if (state.status === "saved" && closedFor !== state.at) {
    setClosedFor(state.at);
    setOpen(false);
  }

  if (!open) {
    return (
      <div className="edit-idea">
        <button
          type="button"
          className="btn"
          onClick={() => {
            setRound((r) => r + 1);
            setOpen(true);
          }}
        >
          Edit idea
        </button>
      </div>
    );
  }
  const failed = state.status === "error" ? state : null;
  return (
    <form key={round} action={action} onSubmit={() => started()} className="card post-form edit-idea-form" aria-label="Edit idea">
      <input type="hidden" name="idea_id" value={ideaId} />
      <div className="field">
        <label htmlFor="edit-title">Title</label>
        <input
          id="edit-title"
          name="title"
          type="text"
          required
          minLength={LIMITS.titleMin}
          maxLength={LIMITS.titleMax}
          autoComplete="off"
          className="input"
          defaultValue={failed ? failed.title : title}
        />
      </div>
      <div className="field">
        <label htmlFor="edit-body">Details</label>
        <textarea
          id="edit-body"
          name="body"
          rows={6}
          maxLength={LIMITS.bodyMax}
          className="textarea"
          defaultValue={failed ? failed.body : body}
        />
      </div>
      {late ? (
        <p className="alert" role="alert">
          {EDIT_NOT_SAVED}
        </p>
      ) : (
        failed && (
          <p className="alert" role="alert">
            {failed.message}
          </p>
        )
      )}
      <div className="form-actions">
        <button type="submit" className="btn btn-primary" disabled={pending && !late}>
          Save
        </button>
        <button type="button" className="cancel-link link-button" onClick={() => setOpen(false)}>
          Cancel
        </button>
      </div>
    </form>
  );
}

/** editIdea, with a failed request (for example a broken connection) caught, so the text stays in the boxes. */
async function editOrKeep(prev: EditState, form: FormData): Promise<EditState> {
  try {
    return await editIdea(prev, form);
  } catch (e) {
    unstable_rethrow(e);
    return { status: "error", message: EDIT_NOT_SAVED, title: String(form.get("title") ?? ""), body: String(form.get("body") ?? "") };
  }
}
