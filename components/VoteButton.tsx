"use client";
import Link from "next/link";
import { usePathname, useSearchParams } from "next/navigation";
import { formatNumber, formatVotes, voteButtonLabel, type VoteState } from "@/lib/feedbox";
import { useVote } from "./useVote";
import { voteFromForm } from "./vote-action";

function UpArrow({ size }: { size: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <path d="M6 15l6-6 6 6" />
    </svg>
  );
}

/** "/sign-in?next=<this page>", so a visitor comes back here after signing in. */
export function useSignInHref(): string {
  const path = usePathname();
  const search = useSearchParams().toString();
  const here = search ? `${path}?${search}` : path;
  return here === "/" ? "/sign-in" : `/sign-in?next=${encodeURIComponent(here)}`;
}

/**
 * The vote button with its count (Main.dc.html, Idea.dc.html). Pressed means
 * "you voted"; pressing again removes your vote. A visitor's button leads to
 * sign-in. `canVote` is false for a visitor, and on a hidden or merged idea.
 *
 * Task MW1c: the button is the submit button of a small form whose action is
 * the vote server action, so a click before the page's scripts have started
 * is sent by the browser itself (as the Contact form is) and stored once; the
 * person comes back to this page at the idea's row (`#idea-<id>`). After the
 * page has started, the click is handled here as before (optimistic count,
 * one request per click) and the form is never submitted.
 */
export function VoteButton({
  ideaId,
  title,
  initial,
  canVote,
  signedIn,
  large = false,
}: {
  ideaId: number;
  title: string;
  initial: VoteState;
  canVote: boolean;
  signedIn: boolean;
  large?: boolean;
}) {
  const signInHref = useSignInHref();
  const path = usePathname();
  const search = useSearchParams().toString();
  const { shown, pending, error, toggle } = useVote(ideaId, initial);
  const className = large ? "vote vote-large" : "vote";
  const arrow = <UpArrow size={large ? 20 : 18} />;
  const count = <span data-testid="vote-count">{formatNumber(shown.count)}</span>;

  if (!signedIn) {
    return (
      <Link href={signInHref} className={className} aria-label={`Sign in to vote for ${title}, ${formatVotes(shown.count)}`}>
        {arrow}
        {count}
      </Link>
    );
  }
  return (
    <form id={`idea-${ideaId}`} className="vote-wrap" action={voteFromForm}>
      <input type="hidden" name="idea" value={ideaId} />
      <input type="hidden" name="want" value={shown.voted ? "take-back" : "vote"} />
      <input type="hidden" name="back" value={search ? `${path}?${search}` : path} />
      <button
        type="submit"
        className={className}
        aria-pressed={shown.voted}
        aria-label={`${voteButtonLabel(shown)}: ${title}`}
        aria-busy={pending}
        disabled={!canVote}
        onClick={(e) => {
          // The page has started: vote without the form (and without leaving the page).
          e.preventDefault();
          void toggle();
        }}
      >
        {arrow}
        {count}
      </button>
      {error && (
        <p className="alert" role="alert">
          {error}
        </p>
      )}
    </form>
  );
}
