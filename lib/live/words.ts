/**
 * The words of live updates (task LU1), shared by the route, the page and the
 * tests. Pure TypeScript.
 */

/** The address the owner's pages ask for the change marker. */
export const CHANGES_PATH = "/api/changes";

/** Refusals and errors of GET /api/changes, in plain words. */
export const CHANGES_REFUSALS = {
  visitor: "Only an owner of this board can ask for its changes. Sign in as an owner first.",
  notOwner: "Only an owner of this board can ask for its changes. You are signed in, but you are not an owner of this board.",
  noBoard: "This deployment has no board, so there are no changes to ask for.",
  failed: "Feedbox could not read the board's changes just now. The page asks again on its own.",
} as const;

/** The pages on which an owner's tab asks for changes: the board and Messages (the header count shows on the board). */
export const LIVE_PATHS: readonly string[] = ["/", "/messages"];
