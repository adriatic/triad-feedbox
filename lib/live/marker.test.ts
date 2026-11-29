import { describe, expect, it } from "vitest";
import { changeMarker, type MarkerRows } from "./marker";

// The change marker (task LU1): changes when an idea, a vote, a comment or a
// message is added, changed or removed, and says nothing about the content.

const base: MarkerRows = {
  ideas: [
    { id: 1, status: "open", vote_count: 3, comment_count: 1, merged_into_id: null, hidden_at: null, updated_at: "2026-11-28T10:00:00Z" },
    { id: 2, status: "planned", vote_count: 0, comment_count: 0, merged_into_id: null, hidden_at: null, updated_at: "2026-11-28T10:00:00Z" },
  ],
  comments: [{ id: 10, idea_id: 1, hidden_at: null }],
  messages: [{ id: 100, read_at: null }],
};
const m0 = changeMarker(base);
const withIdeas = (f: (i: MarkerRows["ideas"][number]) => MarkerRows["ideas"][number]) => ({ ...base, ideas: base.ideas.map(f) });

describe("change marker (task LU1)", () => {
  it("is 64 hexadecimal characters, the same for the same rows in any order", () => {
    expect(m0).toMatch(/^[0-9a-f]{64}$/);
    expect(changeMarker({ ...base, ideas: [...base.ideas].reverse() })).toBe(m0);
  });

  it("changes when an idea is added, changed (status, hidden, merged, title or text) or removed", () => {
    const added = { ...base, ideas: [...base.ideas, { ...base.ideas[1]!, id: 3 }] };
    const markers = [
      changeMarker(added),
      changeMarker(withIdeas((i) => (i.id === 1 ? { ...i, status: "planned" } : i))),
      changeMarker(withIdeas((i) => (i.id === 1 ? { ...i, hidden_at: "2026-11-28T11:00:00Z" } : i))),
      changeMarker(withIdeas((i) => (i.id === 1 ? { ...i, merged_into_id: 2 } : i))),
      changeMarker(withIdeas((i) => (i.id === 1 ? { ...i, updated_at: "2026-11-28T11:00:00Z" } : i))),
      changeMarker({ ...base, ideas: [base.ideas[0]!] }),
    ];
    for (const m of markers) expect(m).not.toBe(m0);
    expect(new Set(markers).size).toBe(markers.length);
  });

  it("changes when a vote is added or taken back (the idea's vote count), and comes back with the count", () => {
    const voted = changeMarker(withIdeas((i) => (i.id === 1 ? { ...i, vote_count: 4 } : i)));
    expect(voted).not.toBe(m0);
    const takenBack = changeMarker(withIdeas((i) => (i.id === 1 ? { ...i, vote_count: 3 } : i)));
    expect(takenBack).not.toBe(voted);
    expect(takenBack).toBe(m0);
  });

  it("changes when a comment is added, hidden, moved by a merge or removed", () => {
    for (const comments of [
      [...base.comments, { id: 11, idea_id: 1, hidden_at: null }],
      [{ id: 10, idea_id: 1, hidden_at: "2026-11-28T11:00:00Z" }],
      [{ id: 10, idea_id: 2, hidden_at: null }],
      [],
    ]) {
      expect(changeMarker({ ...base, comments })).not.toBe(m0);
    }
  });

  it("changes when a message is added, marked read or removed", () => {
    for (const messages of [[...base.messages, { id: 101, read_at: null }], [{ id: 100, read_at: "2026-11-28T11:00:00Z" }], []]) {
      expect(changeMarker({ ...base, messages })).not.toBe(m0);
    }
  });

  it("a removal and an addition together still change it (a set, not a count)", () => {
    expect(changeMarker({ ...base, comments: [{ id: 11, idea_id: 1, hidden_at: null }] })).not.toBe(m0);
    expect(changeMarker({ ...base, messages: [{ id: 101, read_at: null }] })).not.toBe(m0);
  });

  it("does not mix up rows of different kinds", () => {
    const a = changeMarker({ ideas: [], comments: [], messages: [{ id: 1, read_at: null }] });
    const b = changeMarker({ ideas: [], comments: [{ id: 1, idea_id: 0, hidden_at: null }], messages: [] });
    expect(a).not.toBe(b);
  });
});
