import { describe, expect, it } from "vitest";
import { isWebAddress, linkParts, trimAddress, type TextPart } from "./links";

const t = (text: string): TextPart => ({ kind: "text", text });
const l = (href: string): TextPart => ({ kind: "link", text: href, href });
const joined = (parts: TextPart[]) => parts.map((p) => p.text).join("");

describe("Web addresses in details and comments become links (task LINK2)", () => {
  it("a plain address on its own", () => {
    const guide = "https://github.com/adriatic/triad-feedbox/blob/main/docs/USER-GUIDE.md";
    expect(linkParts(guide)).toEqual([l(guide)]);
    expect(linkParts("http://example.com")).toEqual([l("http://example.com")]);
  });

  it("text without an address is one text part, and empty text has no parts", () => {
    expect(linkParts("No address here.")).toEqual([t("No address here.")]);
    expect(linkParts("")).toEqual([]);
  });

  it("two addresses, and the text between them", () => {
    expect(linkParts("See https://a.example/x and http://b.example/y today")).toEqual([
      t("See "),
      l("https://a.example/x"),
      t(" and "),
      l("http://b.example/y"),
      t(" today"),
    ]);
  });

  it("an address at the start and one at the end", () => {
    expect(linkParts("https://start.example is first, last is https://end.example")).toEqual([
      l("https://start.example"),
      t(" is first, last is "),
      l("https://end.example"),
    ]);
  });

  it("trailing punctuation is not part of the address", () => {
    for (const mark of [".", ",", ";", ":", "!", "?", "...", "?!"]) {
      expect(linkParts(`Read https://example.com/guide${mark}`)).toEqual([t("Read "), l("https://example.com/guide"), t(mark)]);
    }
    // Punctuation inside the address stays.
    expect(linkParts("https://example.com/a.b?c=1,2;d=3!x")).toEqual([l("https://example.com/a.b?c=1,2;d=3!x")]);
  });

  it("an unmatched closing bracket or quote is not part of the address; a matched one is", () => {
    expect(linkParts("(see https://example.com/guide)")).toEqual([t("(see "), l("https://example.com/guide"), t(")")]);
    expect(linkParts("[https://example.com].")).toEqual([t("["), l("https://example.com"), t("].")]);
    expect(linkParts("{https://example.com}")).toEqual([t("{"), l("https://example.com"), t("}")]);
    expect(linkParts("'https://example.com'")).toEqual([t("'"), l("https://example.com"), t("'")]);
    expect(linkParts("“https://example.com”")).toEqual([t("“"), l("https://example.com"), t("”")]);
    expect(linkParts("\"https://example.com\"")).toEqual([t("\""), l("https://example.com"), t("\"")]);
    expect(linkParts("https://en.wikipedia.org/wiki/Bracket_(disambiguation)")).toEqual([
      l("https://en.wikipedia.org/wiki/Bracket_(disambiguation)"),
    ]);
    expect(linkParts("(https://en.wikipedia.org/wiki/Bracket_(disambiguation)).")).toEqual([
      t("("),
      l("https://en.wikipedia.org/wiki/Bracket_(disambiguation)"),
      t(")."),
    ]);
  });

  it("javascript:, data:, mailto: and www. without a scheme stay plain text", () => {
    for (const text of [
      "javascript:alert(1)",
      "JavaScript:alert(document.cookie)",
      "data:text/html;base64,PHNjcmlwdD5hbGVydCgxKTwvc2NyaXB0Pg==",
      "mailto:someone@example.com",
      "www.example.com",
      "ftp://example.com/file",
      "https://",
      "https:///path",
      "http:example.com",
    ]) {
      expect(linkParts(text)).toEqual([t(text)]);
    }
  });

  it("an address glued to a word is not a link, so no other scheme can wrap one", () => {
    expect(linkParts("xhttps://example.com")).toEqual([t("xhttps://example.com")]);
    expect(linkParts("javascript://https://example.com")).toEqual([t("javascript://https://example.com")]);
  });

  it("HTML tags in the text stay text; an address inside one is only the address", () => {
    const text = '<a href="https://evil.example/x" onclick="steal()">click</a><script>alert(1)</script>';
    const parts = linkParts(text);
    expect(joined(parts)).toBe(text);
    expect(parts.filter((p) => p.kind === "link")).toEqual([l("https://evil.example/x")]);
    expect(linkParts("<b>bold</b>")).toEqual([t("<b>bold</b>")]);
  });

  it("an address in the middle of a long line, and line breaks kept as they are", () => {
    const before = "word ".repeat(200);
    const after = " more".repeat(200);
    expect(linkParts(`${before}https://example.com/a/very/long/path${after}`)).toEqual([
      t(before),
      l("https://example.com/a/very/long/path"),
      t(after),
    ]);
    expect(linkParts("One\nhttps://example.com\nThree")).toEqual([t("One\n"), l("https://example.com"), t("\nThree")]);
  });

  it("joined again, the parts are always the text itself", () => {
    for (const text of ["a https://x.example/b. c", "((https://x.example)))", "https://x.example?!\n\nhttp://y.example,", "plain"]) {
      expect(joined(linkParts(text))).toBe(text);
    }
  });

  it("trimAddress and isWebAddress on their own", () => {
    expect(trimAddress("https://example.com/a).")).toBe("https://example.com/a");
    expect(trimAddress("https://example.com/(a)")).toBe("https://example.com/(a)");
    expect(isWebAddress("https://example.com")).toBe(true);
    expect(isWebAddress("HTTPS://EXAMPLE.COM")).toBe(true);
    expect(isWebAddress("javascript:alert(1)")).toBe(false);
    expect(isWebAddress("https://")).toBe(false);
  });
});
