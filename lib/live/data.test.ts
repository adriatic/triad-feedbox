import { describe, expect, it, vi } from "vitest";
import { PAGE_SIZE, readAll } from "./data";

// The marker reads every row, page by page (task LU1): the Data API returns at
// most 1000 rows per request, and a change in row 1001 must not go unseen.

describe("readAll (task LU1)", () => {
  it("reads page after page until a page comes back short", async () => {
    const total = PAGE_SIZE * 2 + 5;
    const page = vi.fn(async (from: number, to: number) => ({
      data: Array.from({ length: Math.max(0, Math.min(to, total - 1) - from + 1) }, (_, k) => from + k),
      error: null,
    }));
    const rows = await readAll(page, "rows");
    expect(rows).toHaveLength(total);
    expect(rows[total - 1]).toBe(total - 1);
    expect(page.mock.calls).toEqual([
      [0, PAGE_SIZE - 1],
      [PAGE_SIZE, 2 * PAGE_SIZE - 1],
      [2 * PAGE_SIZE, 3 * PAGE_SIZE - 1],
    ]);
  });

  it("asks once more after a full last page, and stops at an empty one", async () => {
    const page = vi.fn(async (from: number) => ({ data: from === 0 ? Array.from({ length: PAGE_SIZE }, () => 1) : [], error: null }));
    expect(await readAll(page, "rows")).toHaveLength(PAGE_SIZE);
    expect(page).toHaveBeenCalledTimes(2);
  });

  it("fails in words when a read fails (the route answers 500 and the page tries again)", async () => {
    const page = async () => ({ data: null, error: { code: "42501", message: "permission denied" } });
    await expect(readAll(page, "comments")).rejects.toThrow("Could not read the comments for the change marker (42501 permission denied).");
  });
});
