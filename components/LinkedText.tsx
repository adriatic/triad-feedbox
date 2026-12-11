import { Fragment } from "react";
import { linkParts, USER_LINK } from "@/lib/feedbox";

/**
 * Text written by people on the board (an idea's details, a comment), with each
 * http or https address shown as a link (task LINK2). The parts are React text
 * and <a> elements, never HTML from the stored text; the text around the
 * addresses, its line breaks included, is shown as it is.
 */
export function LinkedText({ text }: { text: string }) {
  return (
    <>
      {linkParts(text).map((part, i) =>
        part.kind === "link" ? (
          <a key={i} href={part.href} target={USER_LINK.target} rel={USER_LINK.rel} className="text-link">
            {part.text}
          </a>
        ) : (
          <Fragment key={i}>{part.text}</Fragment>
        ),
      )}
    </>
  );
}
