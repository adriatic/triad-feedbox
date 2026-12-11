/**
 * Web addresses in text (task LINK2): an idea's details and a comment's text
 * are split into plain text and web addresses, so the page can show each
 * address as a link. Only http:// and https:// addresses become links; the
 * stored text is never read as HTML. The page builds React elements from the
 * parts (components/LinkedText.tsx), so nothing in the text can add markup.
 */

export type TextPart = { kind: "text"; text: string } | { kind: "link"; text: string; href: string };

// A candidate starts with http:// or https:// (in any case) at the start of the
// text or after a character that is not a letter, digit or one of "/:._-",
// and runs to the first space, < > " ` or control character.
const CANDIDATE = /https?:\/\/[^\s<>"`\u0000-\u001f\u007f]+/gi;
const BEFORE = /[A-Za-z0-9/:._-]/;

// Punctuation that ends a sentence, not an address.
const TRAILING = ".,;:!?";
// Each closing bracket or quote and its opening one.
const PAIRS: Record<string, string> = { ")": "(", "]": "[", "}": "{", "'": "'", "\u2019": "\u2018", "\u201d": "\u201c", "\u00bb": "\u00ab" };

function count(s: string, ch: string): number {
  let n = 0;
  for (const c of s) if (c === ch) n += 1;
  return n;
}

/** The address without the punctuation that follows it in the sentence. */
export function trimAddress(candidate: string): string {
  let s = candidate;
  for (;;) {
    const last = s[s.length - 1];
    if (last === undefined) return s;
    if (TRAILING.includes(last)) {
      s = s.slice(0, -1);
      continue;
    }
    const open = PAIRS[last];
    if (open !== undefined) {
      const unmatched = open === last ? count(s, last) % 2 === 1 : count(s, last) > count(s, open);
      if (unmatched) {
        s = s.slice(0, -1);
        continue;
      }
    }
    return s;
  }
}

/** True when the text is a whole http or https address with a host. */
export function isWebAddress(text: string): boolean {
  if (!/^https?:\/\/[^/?#\s]/i.test(text)) return false;
  try {
    const url = new URL(text);
    return (url.protocol === "http:" || url.protocol === "https:") && url.hostname.length > 0;
  } catch {
    return false;
  }
}

/** The text as plain parts and web-address parts, in order; joined, the parts are the text again. */
export function linkParts(text: string): TextPart[] {
  const parts: TextPart[] = [];
  let from = 0;
  for (const m of text.matchAll(CANDIDATE)) {
    const start = m.index;
    if (start > 0 && BEFORE.test(text[start - 1] ?? "")) continue;
    const address = trimAddress(m[0]);
    if (!isWebAddress(address)) continue;
    if (start > from) parts.push({ kind: "text", text: text.slice(from, start) });
    parts.push({ kind: "link", text: address, href: address });
    from = start + address.length;
  }
  if (from < text.length) parts.push({ kind: "text", text: text.slice(from) });
  return parts;
}

/** What every link in a user's text carries: a new tab, and no trust passed on. */
export const USER_LINK = { target: "_blank", rel: "noopener noreferrer nofollow ugc" } as const;
