import { createElement } from "react";
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { LinkedText } from "@/components/LinkedText";

const html = (text: string) => renderToStaticMarkup(createElement(LinkedText, { text }));

describe("LinkedText renders addresses as links and everything else as escaped text (task LINK2)", () => {
  it("an address is a link that opens in a new tab, its visible text the address", () => {
    expect(html("See https://example.com/guide.")).toBe(
      'See <a href="https://example.com/guide" target="_blank" rel="noopener noreferrer nofollow ugc" class="text-link">https://example.com/guide</a>.',
    );
  });

  it("HTML in the stored text is shown as text, never as markup", () => {
    const out = html('<img src=x onerror="alert(1)"> https://example.com <script>alert(2)</script>');
    expect(out).not.toContain("<img");
    expect(out).not.toContain("<script");
    expect(out).toContain("&lt;img src=x onerror=&quot;alert(1)&quot;&gt;");
    expect(out).toContain("&lt;script&gt;alert(2)&lt;/script&gt;");
    expect(out.match(/<a /g)).toHaveLength(1);
  });

  it("javascript: and data: never become an href", () => {
    const out = html("javascript:alert(1) data:text/html,<b>x</b>");
    expect(out).not.toContain("<a ");
    expect(out).not.toContain("href");
  });

  it("text without an address renders exactly as before, line breaks included", () => {
    expect(html("One\nTwo & three")).toBe("One\nTwo &amp; three");
  });
});
