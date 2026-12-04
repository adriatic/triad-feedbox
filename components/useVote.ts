"use client";
import { useCallback, useReducer, useRef, useState } from "react";
import { initialVoteButton, VOTE_NOT_REACHED, voteReducer, withTimeLimit, type VoteState } from "@/lib/feedbox";
import { vote } from "./vote-action";

/**
 * Vote and unvote without a page reload (F1 section 3). The click shows at
 * once; the database is the authority. The vote is sent through a server
 * action (task F5b: the browser never calls Supabase itself), which reads the
 * count and the person's own vote back after each change. A second vote by
 * the same person is refused by the primary key on votes (and ignored), so a
 * double click or a second tab never counts twice.
 *
 * Task LU1: when the page is refreshed by live updates, `initial` brings the
 * count from the server. The button takes it, unless a click of this person's
 * is on its way (that answer brings the database's count anyway).
 *
 * Task MW1c: a vote with no answer within the time limit (about 10 s; it may
 * be waiting behind an earlier request of this window that has no answer)
 * says so in words, and the button goes back to what the database last said.
 * If the answer comes later, it still sets the button, unless the person has
 * clicked again since (that click's answer does).
 */
export function useVote(ideaId: number, initial: VoteState) {
  const [button, dispatch] = useReducer(voteReducer, initial, initialVoteButton);
  const [error, setError] = useState<string | null>(null);
  // A new count from the server (a refresh): adjust during render, React's pattern for state that follows props.
  const [seen, setSeen] = useState(initial);
  if (seen.count !== initial.count || seen.voted !== initial.voted) {
    setSeen(initial);
    if (!button.pending) dispatch({ type: "confirmed", state: initial });
  }
  // A second click before React has drawn the first one (a double click) is ignored here.
  const inFlight = useRef(false);

  // The number of the latest click; a late answer only counts if no click came after it.
  const latest = useRef(0);

  const send = useCallback(
    async (want: boolean) => {
      const n = ++latest.current;
      dispatch({ type: "click" });
      setError(null);
      const answer = vote(ideaId, want).catch(() => ({
        ok: false as const,
        message: "Feedbox could not be reached. Check the connection and try again.",
      }));
      const timed = await withTimeLimit(answer);
      if (timed.kind === "late") {
        dispatch({ type: "failed" });
        setError(VOTE_NOT_REACHED);
        void answer.then((result) => {
          if (latest.current !== n) return;
          if (!result.ok) {
            setError(result.message);
            return;
          }
          setError(null);
          dispatch({ type: "confirmed", state: { voted: result.voted, count: result.count } });
        });
        return;
      }
      const result = timed.value;
      if (!result.ok) {
        dispatch({ type: "failed" });
        setError(result.message);
        return;
      }
      dispatch({ type: "confirmed", state: { voted: result.voted, count: result.count } });
    },
    [ideaId],
  );

  const toggle = useCallback(async () => {
    if (inFlight.current || button.pending) return;
    inFlight.current = true;
    try {
      await send(!button.shown.voted);
    } finally {
      inFlight.current = false;
    }
  }, [button.pending, button.shown.voted, send]);

  return { shown: button.shown, pending: button.pending, error, toggle };
}
