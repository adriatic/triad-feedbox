import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { createPoller, FAILURES_BEFORE_PAUSED, LIVE_INTERVAL_MS, type PollerOptions } from "./poller";

// The timing of live updates (task LU1), with fake timers: visible, hidden,
// visible again, and failures; since task LU2, the marker the page was drawn with.

beforeEach(() => vi.useFakeTimers());
afterEach(() => vi.useRealTimers());

/** A server whose answers the test sets: a marker, or a failure. */
function setup(extra: Partial<PollerOptions> = {}) {
  const state = { visible: true, answer: "a" as string | Error };
  const fetchMarker = vi.fn(async () => {
    if (state.answer instanceof Error) throw state.answer;
    return state.answer;
  });
  const onChange = vi.fn();
  const paused: boolean[] = [];
  const poller = createPoller({
    fetchMarker,
    onChange,
    onPausedChange: (p) => paused.push(p),
    isVisible: () => state.visible,
    ...extra,
  });
  return { state, fetchMarker, onChange, paused, poller };
}

/** Let the promise of a request settle (no time passes). */
const settle = () => vi.advanceTimersByTimeAsync(0);
const wait = (ms: number) => vi.advanceTimersByTimeAsync(ms);

describe("live updates: timing (task LU1)", () => {
  it("asks every 5 seconds", () => {
    expect(LIVE_INTERVAL_MS).toBe(5000);
    expect(FAILURES_BEFORE_PAUSED).toBe(3);
  });

  it("while visible: asks at once, then every 5 seconds; the first answer is only remembered", async () => {
    const { fetchMarker, onChange, poller } = setup();
    poller.start();
    await settle();
    expect(fetchMarker).toHaveBeenCalledTimes(1);
    await wait(4999);
    expect(fetchMarker).toHaveBeenCalledTimes(1);
    await wait(1);
    expect(fetchMarker).toHaveBeenCalledTimes(2);
    await wait(5000);
    expect(fetchMarker).toHaveBeenCalledTimes(3);
    expect(onChange).not.toHaveBeenCalled();
    poller.stop();
  });

  it("refreshes once per change of the marker, not when it stays the same", async () => {
    const { state, onChange, poller } = setup();
    poller.start();
    await settle();
    state.answer = "b";
    await wait(5000);
    expect(onChange).toHaveBeenCalledTimes(1);
    await wait(5000);
    await wait(5000);
    expect(onChange).toHaveBeenCalledTimes(1);
    state.answer = "c";
    await wait(5000);
    expect(onChange).toHaveBeenCalledTimes(2);
    // Back to an earlier marker is a change too (for example a vote taken back).
    state.answer = "b";
    await wait(5000);
    expect(onChange).toHaveBeenCalledTimes(3);
    poller.stop();
  });

  it("never sends two requests at once: the next is 5 seconds after the answer", async () => {
    let resolve: (m: string) => void = () => {};
    const fetchMarker = vi.fn(() => new Promise<string>((r) => (resolve = r)));
    const poller = createPoller({ fetchMarker, onChange: vi.fn(), isVisible: () => true });
    poller.start();
    await wait(20_000);
    expect(fetchMarker).toHaveBeenCalledTimes(1);
    resolve("a");
    await settle();
    await wait(4999);
    expect(fetchMarker).toHaveBeenCalledTimes(1);
    await wait(1);
    expect(fetchMarker).toHaveBeenCalledTimes(2);
    poller.stop();
  });

  it("hidden: no requests; visible again: asks at once and sees what changed meanwhile", async () => {
    const { state, fetchMarker, onChange, poller } = setup();
    poller.start();
    await settle();
    expect(fetchMarker).toHaveBeenCalledTimes(1);

    state.visible = false;
    poller.visibilityChanged();
    state.answer = "b";
    await wait(60_000);
    expect(fetchMarker).toHaveBeenCalledTimes(1);
    expect(onChange).not.toHaveBeenCalled();

    state.visible = true;
    poller.visibilityChanged();
    await settle();
    expect(fetchMarker).toHaveBeenCalledTimes(2);
    expect(onChange).toHaveBeenCalledTimes(1);
    // And then every 5 seconds again.
    await wait(5000);
    expect(fetchMarker).toHaveBeenCalledTimes(3);
    poller.stop();
  });

  it("hidden while a request is on its way: its answer is used, but no next request is planned", async () => {
    let resolve: (m: string) => void = () => {};
    const state = { visible: true };
    const fetchMarker = vi.fn(() => new Promise<string>((r) => (resolve = r)));
    const poller = createPoller({ fetchMarker, onChange: vi.fn(), isVisible: () => state.visible });
    poller.start();
    state.visible = false;
    poller.visibilityChanged();
    resolve("a");
    await settle();
    await wait(60_000);
    expect(fetchMarker).toHaveBeenCalledTimes(1);
    poller.stop();
  });

  it("started while hidden: asks only when the tab is shown", async () => {
    const { state, fetchMarker, poller } = setup();
    state.visible = false;
    poller.start();
    await wait(30_000);
    expect(fetchMarker).not.toHaveBeenCalled();
    state.visible = true;
    poller.visibilityChanged();
    await settle();
    expect(fetchMarker).toHaveBeenCalledTimes(1);
    poller.stop();
  });

  it("shown twice quickly: still one request at a time", async () => {
    const { state, fetchMarker, poller } = setup();
    poller.start();
    poller.visibilityChanged();
    poller.visibilityChanged();
    await settle();
    expect(fetchMarker).toHaveBeenCalledTimes(1);
    state.visible = true;
    await wait(5000);
    expect(fetchMarker).toHaveBeenCalledTimes(2);
    poller.stop();
  });

  it("one or two failures are quiet; the third in a row pauses; the next answer resumes", async () => {
    const { state, paused, onChange, poller } = setup();
    poller.start();
    await settle();
    state.answer = new Error("offline");
    await wait(5000);
    await wait(5000);
    expect(paused).toEqual([]);
    await wait(5000);
    expect(paused).toEqual([true]);
    // Still trying every 5 seconds while paused, and the line is shown only once.
    await wait(5000);
    expect(paused).toEqual([true]);
    state.answer = "b";
    await wait(5000);
    expect(paused).toEqual([true, false]);
    expect(onChange).toHaveBeenCalledTimes(1);
    poller.stop();
  });

  it("a success between failures starts the count again", async () => {
    const { state, paused, poller } = setup();
    poller.start();
    await settle();
    for (const answer of [new Error("x"), new Error("x"), "a", new Error("x"), new Error("x")]) {
      state.answer = answer;
      await wait(5000);
    }
    expect(paused).toEqual([]);
    poller.stop();
  });

  it("a failed first request is retried, and the first answer is still only remembered", async () => {
    const { state, fetchMarker, onChange, poller } = setup();
    state.answer = new Error("x");
    poller.start();
    await settle();
    state.answer = "a";
    await wait(5000);
    expect(fetchMarker).toHaveBeenCalledTimes(2);
    expect(onChange).not.toHaveBeenCalled();
    poller.stop();
  });

  it("drawn with a marker: a first answer that differs refreshes at once (task LU2)", async () => {
    // The page was drawn at marker "a"; a member changed the board before the page's first answer.
    const { state, fetchMarker, onChange, poller } = setup({ drawnMarker: "a" });
    state.answer = "b";
    poller.start();
    await settle();
    expect(fetchMarker).toHaveBeenCalledTimes(1);
    expect(onChange).toHaveBeenCalledTimes(1);
    // And then only on the next change.
    await wait(5000);
    expect(onChange).toHaveBeenCalledTimes(1);
    state.answer = "c";
    await wait(5000);
    expect(onChange).toHaveBeenCalledTimes(2);
    poller.stop();
  });

  it("drawn with a marker: a first answer that is the same does not refresh (task LU2)", async () => {
    const { onChange, poller } = setup({ drawnMarker: "a" });
    poller.start();
    await settle();
    await wait(5000);
    expect(onChange).not.toHaveBeenCalled();
    poller.stop();
  });

  it("drawn with a marker and opened hidden: the first answer when shown is compared with it (task LU2)", async () => {
    const { state, fetchMarker, onChange, poller } = setup({ drawnMarker: "a" });
    state.visible = false;
    poller.start();
    state.answer = "b";
    await wait(30_000);
    expect(fetchMarker).not.toHaveBeenCalled();
    state.visible = true;
    poller.visibilityChanged();
    await settle();
    expect(onChange).toHaveBeenCalledTimes(1);
    poller.stop();
  });

  it("no drawn marker (the server could not read it): the first answer is only remembered (task LU2)", async () => {
    const { state, onChange, poller } = setup({ drawnMarker: null });
    state.answer = "b";
    poller.start();
    await settle();
    expect(onChange).not.toHaveBeenCalled();
    poller.stop();
  });

  it("stopped: no more requests, and an answer on its way is ignored", async () => {
    let resolve: (m: string) => void = () => {};
    const onChange = vi.fn();
    let n = 0;
    const fetchMarker = vi.fn(() => (n++ === 0 ? Promise.resolve("a") : new Promise<string>((r) => (resolve = r))));
    const poller = createPoller({ fetchMarker, onChange, isVisible: () => true });
    poller.start();
    await settle();
    await wait(5000);
    poller.stop();
    resolve("b");
    await wait(60_000);
    expect(onChange).not.toHaveBeenCalled();
    expect(fetchMarker).toHaveBeenCalledTimes(2);
  });
});
