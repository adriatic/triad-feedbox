// The usual repository files of an open-source project (task OSF7): they exist,
// the README points to them, the version is 1.0.0, and they hold nothing personal.
import { readFileSync, existsSync } from "node:fs";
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
});
