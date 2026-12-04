import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { ANSWER_TIME_LIMIT_MS, withTimeLimit } from "./time-limit";

describe("A time limit on the server's answer (task MW1c)", () => {
  beforeEach(() => vi.useFakeTimers());
  afterEach(() => vi.useRealTimers());

  it("is about ten seconds", () => {
    expect(ANSWER_TIME_LIMIT_MS).toBe(10_000);
  });

  it("an answer within the limit is passed on", async () => {
    const timed = withTimeLimit(Promise.resolve(42), 1_000);
    await expect(timed).resolves.toEqual({ kind: "answer", value: 42 });
  });

  it("no answer within the limit is 'late', and the answer itself still comes afterwards", async () => {
    let answer!: (v: string) => void;
    const request = new Promise<string>((r) => (answer = r));
    const timed = withTimeLimit(request, 1_000);
    vi.advanceTimersByTime(1_000);
    await expect(timed).resolves.toEqual({ kind: "late" });
    answer("ok");
    await expect(request).resolves.toBe("ok");
  });

  it("a request that fails within the limit fails", async () => {
    await expect(withTimeLimit(Promise.reject(new Error("offline")), 1_000)).rejects.toThrow("offline");
  });
});
