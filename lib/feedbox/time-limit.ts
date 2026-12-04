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
