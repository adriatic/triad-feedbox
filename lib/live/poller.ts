/**
 * Live updates (task LU1): the timing of the owner's page asking the Feedbox
 * server for the board's change marker (decision of 2026-11-28, 5:23 PM:
 * every 5 seconds while the page is open and visible; no Supabase Realtime).
 *
 * Pure TypeScript with no React, Next or Supabase import, so the timing is
 * tested in `unit` (poller.test.ts) with fake timers. The page supplies how to
 * ask for the marker, what to do when it changes, and whether the tab is
 * visible.
 *
 * The rules:
 * - While the page is visible: ask at once, then 5 seconds after each answer
 *   (never two requests at the same time).
 * - The marker the page was drawn with (drawnMarker, task LU2) is the first
 *   one to compare with, so a change made after the page was drawn and before
 *   its first answer shows at that first answer. Without it (the server could
 *   not read it), the first answer is only remembered. Every answer that
 *   differs from the last one calls onChange (the page then refreshes what it
 *   shows).
 * - While the tab is hidden: no requests. When it is shown again: ask at once.
 * - A failed request is quiet. After FAILURES_BEFORE_PAUSED failures in a row,
 *   onPausedChange(true); at the next answer, onPausedChange(false).
 */

export const LIVE_INTERVAL_MS = 5_000;
export const FAILURES_BEFORE_PAUSED = 3;

/** The one quiet line an owner sees after several failed requests in a row. */
export const LIVE_PAUSED_TEXT = "Live updates are paused. They start again on their own when Feedbox can be reached.";

export interface PollerTimers {
  setTimeout(fn: () => void, ms: number): unknown;
  clearTimeout(handle: unknown): void;
}

export interface PollerOptions {
  /** Ask the server for the marker; rejects (throws) when the request fails. */
  fetchMarker: () => Promise<string>;
  /** The marker the server read when it drew the page (task LU2); null or absent when it could not. */
  drawnMarker?: string | null;
  /** The marker differs from the last one: refresh what the page shows. */
  onChange: () => void;
  /** Updates paused (true, after several failures in a row) or working again (false). */
  onPausedChange?: (paused: boolean) => void;
  /** Whether the browser tab is visible now. */
  isVisible: () => boolean;
  intervalMs?: number;
  failuresBeforePaused?: number;
  timers?: PollerTimers;
}

export interface Poller {
  /** Begin (asks at once if the tab is visible). */
  start(): void;
  /** Stop for good: no further requests, and a request on its way is ignored. */
  stop(): void;
  /** Call when the tab's visibility changes. */
  visibilityChanged(): void;
}

export function createPoller(options: PollerOptions): Poller {
  const intervalMs = options.intervalMs ?? LIVE_INTERVAL_MS;
  const failuresBeforePaused = options.failuresBeforePaused ?? FAILURES_BEFORE_PAUSED;
  const timers: PollerTimers = options.timers ?? {
    setTimeout: (fn, ms) => globalThis.setTimeout(fn, ms),
    clearTimeout: (h) => globalThis.clearTimeout(h as ReturnType<typeof setTimeout>),
  };

  let running = false;
  let timer: unknown = null;
  let inFlight = false;
  let last: string | null = options.drawnMarker ?? null;
  let failures = 0;
  let paused = false;

  function clearTimer() {
    if (timer !== null) {
      timers.clearTimeout(timer);
      timer = null;
    }
  }

  function setPaused(value: boolean) {
    if (paused === value) return;
    paused = value;
    options.onPausedChange?.(value);
  }

  function scheduleNext() {
    clearTimer();
    if (!running || !options.isVisible()) return;
    timer = timers.setTimeout(() => {
      timer = null;
      void tick();
    }, intervalMs);
  }

  async function tick() {
    if (!running || inFlight || !options.isVisible()) return;
    inFlight = true;
    let marker: string | null = null;
    try {
      marker = await options.fetchMarker();
    } catch {
      marker = null;
    }
    inFlight = false;
    if (!running) return;
    if (marker === null) {
      failures += 1;
      if (failures >= failuresBeforePaused) setPaused(true);
    } else {
      failures = 0;
      setPaused(false);
      if (last !== null && marker !== last) {
        last = marker;
        options.onChange();
      } else {
        last = marker;
      }
    }
    scheduleNext();
  }

  return {
    start() {
      if (running) return;
      running = true;
      void tick();
    },
    stop() {
      running = false;
      clearTimer();
    },
    visibilityChanged() {
      if (!running) return;
      clearTimer();
      // Shown again: ask at once (a request still on its way schedules the next one itself).
      if (options.isVisible()) void tick();
    },
  };
}
