// .env.example (task OSF2): the four settings the app reads, each explained,
// with local defaults and no secret.
import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";

const root = join(__dirname, "..");
const text = readFileSync(join(root, ".env.example"), "utf8");
const lines = text.split("\n");
const settings = Object.fromEntries(
  lines.filter((l) => /^[A-Z_]+=/.test(l)).map((l) => [l.slice(0, l.indexOf("=")), l.slice(l.indexOf("=") + 1)]),
);

describe(".env.example", () => {
  it("names exactly the settings the app code reads", () => {
    const read = execFileSync("git", ["grep", "-h", "-o", "-E", "process\\.env\\.[A-Z_]+", "--", "app", "components", "lib", "proxy.ts", "next.config.ts"],
      { cwd: root, encoding: "utf8" })
      .split("\n").filter(Boolean).map((m) => m.replace("process.env.", ""));
    expect(Object.keys(settings).sort()).toEqual([...new Set(read)].sort());
    expect(Object.keys(settings).sort()).toEqual([
      "FEEDBOX_BOARD_SLUG", "NEXT_PUBLIC_SITE_URL", "NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY", "NEXT_PUBLIC_SUPABASE_URL",
    ]);
  });

  it("explains each setting in the comment lines just above it", () => {
    for (const name of Object.keys(settings)) {
      const at = lines.findIndex((l) => l.startsWith(`${name}=`));
      expect(lines[at - 1], name).toMatch(/^# \S/);
    }
  });

  it("gives the local defaults and holds no key", () => {
    expect(settings.NEXT_PUBLIC_SUPABASE_URL).toBe("http://127.0.0.1:55421");
    expect(settings.FEEDBOX_BOARD_SLUG).toBe("lumen");
    expect(settings.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY).toBe("");
    expect(settings.NEXT_PUBLIC_SITE_URL).toBe("");
    expect(text).not.toMatch(/sb_(publishable|secret)_[A-Za-z0-9_-]{8,}|eyJ[A-Za-z0-9_-]{10,}/);
  });

  it("is the only .env file git keeps; .env.local stays ignored", () => {
    const ignored = (path: string) => {
      try { execFileSync("git", ["check-ignore", "-q", path], { cwd: root }); return true; } catch { return false; }
    };
    expect(ignored(".env.example")).toBe(false);
    expect(ignored(".env.local")).toBe(true);
    expect(ignored(".env")).toBe(true);
  });

  it("the README says to copy it to .env.local", () => {
    expect(readFileSync(join(root, "README.md"), "utf8")).toContain("cp .env.example .env.local");
  });
});
