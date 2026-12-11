// The usual repository files of an open-source project (task OSF7): they exist,
// the README points to them, the version is 1.0.0, and they hold nothing personal.
import { readFileSync, existsSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { join } from "node:path";
import { describe, expect, it } from "vitest";

const root = join(__dirname, "..");
const read = (p: string) => readFileSync(join(root, p), "utf8");
const files = [
  "CONTRIBUTING.md",
  "SECURITY.md",
  "CHANGELOG.md",
  ".github/ISSUE_TEMPLATE/bug_report.md",
  ".github/pull_request_template.md",
];

describe("the repository files", () => {
  it.each(files)("%s exists", (f) => {
    expect(existsSync(join(root, f))).toBe(true);
  });

  it.each(["CONTRIBUTING.md", "SECURITY.md", "CHANGELOG.md"])("the README links %s", (f) => {
    expect(read("README.md")).toContain(`](${f})`);
  });

  it("the version is 1.0.0 in package.json and package-lock.json", () => {
    expect(JSON.parse(read("package.json")).version).toBe("1.0.0");
    const lock = JSON.parse(read("package-lock.json"));
    expect(lock.version).toBe("1.0.0");
    expect(lock.packages[""].version).toBe("1.0.0");
  });

  it("the changelog has a section for that version", () => {
    expect(read("CHANGELOG.md")).toMatch(/^## \[1\.0\.0\] - (Unreleased|\d{4}-\d{2}-\d{2})$/m);
  });

  it("security reports go to the private reporting, not to an email address", () => {
    const security = read("SECURITY.md");
    expect(security).toContain("security/advisories/new");
    expect(security).not.toMatch(/[\w.+-]+@[\w-]+\.[\w.]+/);
  });

  it.each(files)("%s holds nothing personal or deployment-specific", (f) => {
    expect(read(f)).not.toMatch(/feedbox-(preview|prod)|Nikolaj|\bNik\b|congral|pactresearch|triad-feedbox-delta|nikolaj-iva|\/Users\//i);
  });

  it("the README links Feedbox's own board, near the top (task RDM1)", () => {
    const readme = read("README.md");
    const link = "[https://feedbox.pactresearch.net](https://feedbox.pactresearch.net)";
    expect(readme).toContain(`Feedbox is developed with Feedbox: its ideas and roadmap are on its own board, ${link}.`);
    expect(readme.indexOf(link)).toBeLessThan(readme.indexOf("## Run it locally"));
  });

  it("the README links the TRIAD repository next to its TRIAD sentence (task U7c-b)", () => {
    const readme = read("README.md");
    const link = "[https://github.com/adriatic/triad](https://github.com/adriatic/triad)";
    expect(readme).toContain(`without that person's word. TRIAD itself, with its guides and templates, is at ${link}.`);
  });

  it("docs/USER-GUIDE.md exists, and the README links it (task OSF7b)", () => {
    expect(existsSync(join(root, "docs/USER-GUIDE.md"))).toBe(true);
    expect(read("README.md")).toContain("](docs/USER-GUIDE.md)");
  });

  // Since task OSF6 the Production address is https://feedbox.pactresearch.net. The
  // earlier vercel.app address still answers, so a line may name it, but only beside
  // the current one. Not checked: supabase/history/ (kept as it ran) and the tests'
  // lists of words that must not appear.
  it("no file outside history describes triad-feedbox-delta.vercel.app as the Production address (task OSF7b)", () => {
    const tracked = execFileSync("git", ["ls-files"], { cwd: root, encoding: "utf8" })
      .split("\n")
      .filter((f) => f && !f.startsWith("supabase/history/") && /\.(md|ts|tsx|sql|sh|json|toml|yml|yaml|conf|example)$/.test(f));
    const stale: string[] = [];
    for (const f of [...tracked, "docs/USER-GUIDE.md"]) {
      if (f === "tests/repo-files.test.ts" || !existsSync(join(root, f))) continue;
      read(f).split("\n").forEach((line, i) => {
        if (!line.includes("triad-feedbox-delta")) return;
        if (f.startsWith("tests/") && line.includes("not.toMatch")) return;
        if (!line.includes("feedbox.pactresearch.net")) stale.push(`${f}:${i + 1}`);
      });
    }
    expect(stale).toEqual([]);
  });
});
