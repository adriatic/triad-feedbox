// INSTALL.md (task OSF5): the installer's guide names every set-up script, every
// migration and every setting the app reads, and holds none of the author's values.
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";

const root = join(__dirname, "..");
const install = readFileSync(join(root, "INSTALL.md"), "utf8");
const setupFiles = readdirSync(join(root, "supabase", "setup")).filter((f) => f.endsWith(".sql")).sort();
const migrations = readdirSync(join(root, "supabase", "migrations")).filter((f) => f.endsWith(".sql")).sort();
const settings = readFileSync(join(root, ".env.example"), "utf8")
  .split("\n").filter((l) => /^[A-Z_]+=/.test(l)).map((l) => l.slice(0, l.indexOf("=")));

describe("INSTALL.md", () => {
  it("has the set-up scripts, migrations and settings to name", () => {
    expect(setupFiles.length).toBe(8);
    expect(migrations.length).toBe(7);
    expect(settings).toEqual([
      "NEXT_PUBLIC_SUPABASE_URL", "NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY", "FEEDBOX_BOARD_SLUG", "NEXT_PUBLIC_SITE_URL",
    ]);
  });

  it.each(setupFiles)("names supabase/setup/%s", (file) => {
    expect(install).toContain(file);
  });

  it.each(migrations)("names the migration %s", (file) => {
    expect(install).toContain(file);
  });

  it("lists the migrations oldest first", () => {
    const at = migrations.map((m) => install.indexOf(m));
    expect([...at].sort((a, b) => a - b)).toEqual(at);
  });

  it.each(settings)("names the setting %s", (name) => {
    expect(install).toContain(`\`${name}\``);
  });

  it("names the two email templates and their subjects as supabase/config.toml has them", () => {
    const config = readFileSync(join(root, "supabase", "config.toml"), "utf8");
    for (const template of ["confirmation", "magic_link"]) {
      const subject = config.match(new RegExp(`\\[auth\\.email\\.template\\.${template}\\]\\nsubject = "([^"]+)"`))?.[1];
      expect(subject, template).toBeDefined();
      expect(install).toContain(`subject \`${subject}\``);
      expect(install).toContain(`supabase/templates/${template}.html`);
    }
  });

  it("holds none of the author's values", () => {
    // The examples myfeedbox-prod and myfeedbox-preview are not the author's project names.
    expect(install).not.toMatch(/(?<![a-z])feedbox-(preview|prod)\b|Nikolaj|\bNik\b|congral|pactresearch|triad-feedbox-delta|adriatic|nikolaj-ivancics/i);
  });

  it("never asks for a secret key in the app", () => {
    // sb_secret_ appears only to say it is never used.
    for (const line of install.split("\n").filter((l) => l.includes("sb_secret_") || /secret key/i.test(l))) {
      expect(line, line).toMatch(/never|needs none|not/i);
    }
  });
});
