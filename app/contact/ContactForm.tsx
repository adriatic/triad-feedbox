"use client";
import { useActionState, useRef, useState } from "react";
import { MESSAGE_MAX, MESSAGE_WORDS, messageCounter, messageLength } from "@/lib/messages/core";
import { ANSWER_TIME_LIMIT_MS } from "@/lib/feedbox";
import { sendToOwner, type ContactState } from "./actions";

/**
 * The message box on /contact, for a signed-in person (task CT1).
 *
 * Task MW1c: a message with no answer within the time limit (about 10 s)
 * says so in words, keeps the text in the box and makes Send usable again.
 * If the answer comes later, it still shows (the box empties on "sent").
 *
 * Task OSF3: each message carries a key the browser makes
 * (crypto.randomUUID()) when Send is pressed, in the hidden field client_key.
 * Every retry of the same text sends the same key, so the database stores the
 * message once. A changed text is a new message with a new key. After "sent"
 * the box is drawn again, and the next message gets a new key.
 */
export function ContactForm() {
  const [state, action, pending] = useActionState<ContactState, FormData>(sendToOwner, { status: "idle" });
  // Each Send after the page has started is numbered; `lateFor` is the Send whose time limit has passed.
  const [attempt, setAttempt] = useState(0);
  const [lateFor, setLateFor] = useState(-1);
  const late = pending && lateFor === attempt;
  function started() {
    const n = attempt + 1;
    setAttempt(n);
    setTimeout(() => setLateFor(n), ANSWER_TIME_LIMIT_MS);
  }
  // After sending, the form is drawn again (key), so the box is empty.
  const key = state.status === "sent" ? `sent-${state.at}` : "form";
  return <MessageBox key={key} state={state} action={action} pending={pending && !late} late={late} onSend={started} />;
}

function MessageBox({
  state,
  action,
  pending,
  late,
  onSend,
}: {
  state: ContactState;
  action: (form: FormData) => void;
  pending: boolean;
  late: boolean;
  onSend: () => void;
}) {
  const [text, setText] = useState(state.status === "error" ? state.body : "");
  // The key is made when Send is pressed, in the browser only: React reads the
  // form's fields after onSubmit, so the hidden field holds it by then. A form
  // sent before the page's script has started carries no key and is stored as
  // before OSF3.
  const keyField = useRef<HTMLInputElement>(null);
  const sentWith = useRef<{ text: string; key: string } | null>(null);
  function submitted() {
    if (sentWith.current?.text !== text) sentWith.current = { text, key: crypto.randomUUID() };
    if (keyField.current) keyField.current.value = sentWith.current.key;
    onSend();
  }
  const over = messageLength(text) > MESSAGE_MAX;
  return (
    <form action={action} onSubmit={submitted} className="card contact-form">
      <input ref={keyField} type="hidden" name="client_key" defaultValue="" />
      <label htmlFor="message-body" className="label">
        {MESSAGE_WORDS.label}
      </label>
      <textarea
        id="message-body"
        name="body"
        rows={6}
        required
        maxLength={MESSAGE_MAX}
        className="textarea"
        value={text}
        onChange={(e) => setText(e.target.value)}
        aria-describedby="message-counter message-shown"
      />
      <span id="message-counter" className={over ? "hint counter counter-over" : "hint counter"} aria-live="polite" data-testid="message-counter">
        {messageCounter(text)}
      </span>
      {state.status === "sent" && !late && (
        <p className="notice" role="status">
          {MESSAGE_WORDS.sent}
        </p>
      )}
      {late ? (
        <p className="alert" role="alert">
          {MESSAGE_WORDS.notSent}
        </p>
      ) : (
        state.status === "error" && (
          <p className="alert" role="alert">
            {state.message}
          </p>
        )
      )}
      <p id="message-shown" className="muted contact-shown">
        {MESSAGE_WORDS.shownToOwner}
      </p>
      <div>
        <button type="submit" className="btn btn-primary" disabled={pending}>
          {MESSAGE_WORDS.send}
        </button>
      </div>
    </form>
  );
}
