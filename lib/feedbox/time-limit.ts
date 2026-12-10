/**
 * A time limit on an answer from the server (task MW1c). A server action of
 * Next.js waits behind any earlier one of the same window, and a request that
 * gets no answer (a stalled connection) holds it for ever; the person would
 * see a busy button and nothing else. After this long the page says in words
 * that the action has not got through, and lets the person try again.
 */
export const ANSWER_TIME_LIMIT_MS = 10_000;

export type Timed<T> = { kind: "answer"; value: T } | { kind: "late" };

/** The answer, if it comes within `ms`; otherwise "late" (the answer may still come later). */
export function withTimeLimit<T>(answer: Promise<T>, ms: number = ANSWER_TIME_LIMIT_MS): Promise<Timed<T>> {
  let timer: ReturnType<typeof setTimeout> | undefined;
  const late = new Promise<Timed<T>>((resolve) => {
    timer = setTimeout(() => resolve({ kind: "late" }), ms);
  });
  return Promise.race([answer.then((value): Timed<T> => ({ kind: "answer", value })), late]).finally(() => clearTimeout(timer));
}

/**
 * What the idea and comment forms say when a post has no answer within the
 * time limit, or its request failed (task OSF4c), in the contact form's words
 * (MESSAGE_WORDS.notSent). The text stays in the box, and the button can be
 * pressed again: the form's key makes a retry of a stored post harmless.
 */
export const POST_NOT_SENT = {
  idea: "Your idea has not been posted yet. Check the connection and try again; your text is kept.",
  comment: "Your comment has not been posted yet. Check the connection and try again; your text is kept.",
} as const;

/** What the Edit idea form says when a save has no answer within the time limit, or its request failed (task EDIT1). */
export const EDIT_NOT_SAVED = "Your changes have not been saved yet. Check the connection and try again; your text is kept.";
