"use client";
import { useState } from "react";
import { ANSWER_TIME_LIMIT_MS } from "@/lib/feedbox";

/**
 * The contact form's time limit (task MW1c), for the idea and comment forms
 * (task OSF4c). Call `started()` when the button is pressed. `late` is true
 * while that press has had no answer for ANSWER_TIME_LIMIT_MS: the form then
 * says so, keeps the text and lets the person press again. A new press starts
 * a new limit; an answer that comes later still shows.
 */
export function useAnswerTimeLimit(pending: boolean): { late: boolean; started: () => void } {
  const [attempt, setAttempt] = useState(0);
  const [lateFor, setLateFor] = useState(-1);
  function started() {
    const n = attempt + 1;
    setAttempt(n);
    setTimeout(() => setLateFor(n), ANSWER_TIME_LIMIT_MS);
  }
  return { late: pending && lateFor === attempt, started };
}

/**
 * The form's key for one text (task OSF4c): made when the button is pressed,
 * the same for every retry of the same text, a new one when the text changes.
 */
export function keyFor(last: { text: string; key: string } | null, text: string): { text: string; key: string } {
  return last?.text === text ? last : { text, key: crypto.randomUUID() };
}
