// SQL is code (task F3c): the SQL files Nik pastes into the Supabase SQL Editor.
import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";
import { headerProblems, pastedSqlFiles } from "../scripts/sql-files";

const root = join(__dirname, "..");
const read = (path: string) => readFileSync(join(root, path), "utf8");

describe("pasted SQL files", () => {
  const files = pastedSqlFiles(root);

  it("include the seed, the production scripts, the markers and the checks", () => {
    expect(files).toEqual(expect.arrayContaining([
      "supabase/seed.sql",
      "supabase/history/nik/production/board-feedbox.sql",
      "supabase/history/nik/production/undo-feedbox-v1.sql",
      "supabase/history/nik/marker/feedbox-preview.sql",
      "supabase/history/nik/marker/feedbox-prod.sql",
      "supabase/history/nik/checks/prod-before-migration.sql",
      "supabase/history/nik/checks/prod-after-migration.sql",
      "supabase/history/nik/checks/preview-seed.sql",
      "supabase/history/nik/checks/prod-ready-for-board.sql",
      "supabase/history/nik/checks/prod-board.sql",
      "supabase/history/nik/production/owner-nik.sql",
      "supabase/history/nik/checks/prod-owner.sql",
      "supabase/history/nik/apply/preview-board-owner-ids.sql",
      "supabase/history/nik/apply/prod-board-owner-ids.sql",
      "supabase/history/nik/checks/preview-board-owner-ids.sql",
      "supabase/history/nik/checks/prod-board-owner-ids.sql",
      "supabase/history/nik/preview/owner-nik.sql",
      "supabase/history/nik/checks/preview-owner-nik.sql",
      "supabase/history/nik/people/remove-person.sql",
      "supabase/history/nik/checks/person-removal.sql",
      "supabase/history/nik/apply/preview-merge-undo.sql",
      "supabase/history/nik/apply/prod-merge-undo.sql",
      "supabase/history/nik/checks/preview-merge-undo.sql",
      "supabase/history/nik/checks/prod-merge-undo.sql",
      "supabase/history/nik/apply/preview-messages.sql",
      "supabase/history/nik/apply/prod-messages.sql",
      "supabase/history/nik/checks/preview-messages.sql",
      "supabase/history/nik/checks/prod-messages.sql",
      "supabase/history/nik/apply/preview-message-key.sql",
      "supabase/history/nik/apply/prod-message-key.sql",
      "supabase/history/nik/checks/preview-message-key-before.sql",
      "supabase/history/nik/checks/prod-message-key-before.sql",
      "supabase/history/nik/checks/preview-message-key.sql",
      "supabase/history/nik/checks/prod-message-key.sql",
      "supabase/history/nik/apply/preview-post-key.sql",
      "supabase/history/nik/apply/prod-post-key.sql",
      "supabase/history/nik/checks/preview-post-key.sql",
      "supabase/history/nik/checks/prod-post-key.sql",
      "supabase/history/nik/apply/preview-edit-idea.sql",
      "supabase/history/nik/apply/prod-edit-idea.sql",
      "supabase/history/nik/checks/preview-edit-idea.sql",
      "supabase/history/nik/checks/prod-edit-idea.sql",
      "supabase/setup/project-marker.sql",
      "supabase/setup/project-marker-check.sql",
      "supabase/setup/board.sql",
      "supabase/setup/board-check.sql",
      "supabase/setup/first-owner.sql",
      "supabase/setup/first-owner-check.sql",
      "supabase/setup/remove-person.sql",
      "supabase/setup/remove-person-check.sql",
    ]));
  });

  it("keep no pasted SQL in the old folders: Nik's scripts are in supabase/history/nik (task OSF2)", () => {
    for (const dir of ["production", "apply", "preview", "people", "checks"]) {
      expect(existsSync(join(root, "supabase", dir)), `supabase/${dir}`).toBe(false);
    }
    expect(files.filter((f) => f.startsWith("supabase/marker/"))).toEqual(["supabase/marker/local.sql"]);
  });

  it.each(files)("%s names itself, its line count and its last line", (path) => {
    expect(headerProblems(path, read(path))).toEqual([]);
  });
});

describe("check scripts", () => {
  // Nik's checks (moved unchanged, task OSF2) and the set-up checks for a new installer.
  const checks = pastedSqlFiles(root).filter((f) =>
    f.startsWith("supabase/history/nik/checks/") || /^supabase\/setup\/.+-check\.sql$/.test(f));
  const block = (text: string, name: string) => {
    const match = text.match(new RegExp(`-- shared:${name}:begin[\\s\\S]*?-- shared:${name}:end`));
    return match?.[0];
  };

  it.each(["project", "fingerprint", "counts", "result"])("share the block %s word for word", (name) => {
    const blocks = checks.map((f) => block(read(f), name));
    expect(blocks.every((b) => b !== undefined)).toBe(true);
    expect(new Set(blocks).size).toBe(1);
  });

  it.each(checks)("%s is one read-only SELECT (no statement that changes anything)", (path) => {
    // Code only: drop comment lines and the text inside '...' string literals.
    const body = read(path)
      .split("\n").filter((l) => !l.trimStart().startsWith("--")).join("\n")
      .replace(/'(?:[^']|'')*'/g, "''");
    expect(body).not.toContain("$");
    expect(body).not.toMatch(/\b(insert|update|delete|create|drop|alter|grant|revoke|truncate|do)\s/i);
    expect(body.match(/;/g)?.length).toBe(1);
  });
});

describe("changing scripts that check the migration", () => {
  it("owner-nik.sql uses the fingerprint block of the checks word for word", () => {
    const shared = read("supabase/history/nik/checks/prod-board.sql").match(/-- shared:fingerprint:begin[\s\S]*?-- shared:fingerprint:end/)?.[0];
    expect(shared).toBeDefined();
    expect(read("supabase/history/nik/production/owner-nik.sql")).toContain(shared!);
  });
});

describe("the Feedbox v1 migration", () => {
  it("is exactly the reviewed file applied on feedbox-preview (423572c), never edited", () => {
    const text = read("supabase/migrations/20261113000000_feedbox_v1.sql");
    expect(createHash("sha256").update(text).digest("hex"))
      .toBe("25077cb5974b0810601816af39297a082cdd5b97a350e842a9832970d6795384");
  });
});

describe("the O2 migration (board_owner_ids, decision F5-D1)", () => {
  const path = "supabase/migrations/20261118000000_board_owner_ids.sql";
  const migration = read(path);
  // The statements: everything after the leading comment lines.
  const statements = migration.split("\n");
  const first = statements.findIndex((l) => l !== "" && !l.startsWith("--"));
  const body = statements.slice(first).join("\n").trimEnd();

  it("is exactly the reviewed file (task O2), never edited after it has run on feedbox-preview", () => {
    expect(createHash("sha256").update(migration).digest("hex"))
      .toBe("e5b84fb52cea9182e085778f421ced8ec956e7d8dfe755d4be73ca81828cfa52");
  });

  it.each(["preview", "prod"])("supabase/history/nik/apply/%s-board-owner-ids.sql runs the migration's statements word for word", (project) => {
    const pasted = read(`supabase/history/nik/apply/${project}-board-owner-ids.sql`);
    const between = pasted.match(/-- migration:begin\n([\s\S]*?)\n-- migration:end/)?.[1];
    expect(between).toBe(body);
  });

  it.each(["preview", "prod"])("supabase/history/nik/apply/%s-board-owner-ids.sql uses the fingerprint block of the checks word for word", (project) => {
    const shared = read("supabase/history/nik/checks/prod-board.sql").match(/-- shared:fingerprint:begin[\s\S]*?-- shared:fingerprint:end/)?.[0];
    expect(shared).toBeDefined();
    expect(read(`supabase/history/nik/apply/${project}-board-owner-ids.sql`)).toContain(shared!);
  });

  it.each([
    ["supabase/history/nik/apply/preview-board-owner-ids.sql", "supabase/history/nik/apply/prod-board-owner-ids.sql"],
    ["supabase/history/nik/checks/preview-board-owner-ids.sql", "supabase/history/nik/checks/prod-board-owner-ids.sql"],
  ])("%s and %s differ only in the project they are for", (preview, prod) => {
    const strip = (text: string) => text
      .split("\n").slice(1).join("\n")  // the header line names the file and its line count
      .replaceAll("feedbox-preview", "PROJECT").replaceAll("feedbox-prod", "PROJECT")
      .replaceAll("preview-board-owner-ids", "FILE").replaceAll("prod-board-owner-ids", "FILE")
      .replace(/^-- Run once[\s\S]*?\n--\n/m, "");
    expect(strip(read(prod))).toBe(strip(read(preview)));
  });
});

describe("the F6a migration (the merge log and undo_merge)", () => {
  const path = "supabase/migrations/20261118120000_merge_undo.sql";
  const migration = read(path);
  const lines = migration.split("\n");
  const first = lines.findIndex((l) => l !== "" && !l.startsWith("--"));
  const body = lines.slice(first).join("\n").trimEnd();

  it("is exactly the reviewed file (task F6a), never edited after it has run on feedbox-preview", () => {
    expect(createHash("sha256").update(migration).digest("hex"))
      .toBe("bfa9404f0988121cad0fe1a3c0aa3b7414e850fc4aabbf7d19337f88a6d9409f");
  });

  it("holds no email column and no email address", () => {
    expect(body).not.toMatch(/mail/i);
    expect(body).not.toMatch(/@/);
  });

  it.each(["preview", "prod"])("supabase/history/nik/apply/%s-merge-undo.sql runs the migration's statements word for word", (project) => {
    const pasted = read(`supabase/history/nik/apply/${project}-merge-undo.sql`);
    const between = pasted.match(/-- migration:begin\n([\s\S]*?)\n-- migration:end/)?.[1];
    expect(between).toBe(body);
  });

  it.each(["preview", "prod"])("supabase/history/nik/apply/%s-merge-undo.sql uses the fingerprint block of the checks word for word and expects v1 + O2", (project) => {
    const shared = read("supabase/history/nik/checks/prod-board.sql").match(/-- shared:fingerprint:begin[\s\S]*?-- shared:fingerprint:end/)?.[0];
    expect(shared).toBeDefined();
    const text = read(`supabase/history/nik/apply/${project}-merge-undo.sql`);
    expect(text).toContain(shared!);
    expect(text).toContain("'ea60181fdd11e237aa19ee5d6d6c186d'");
  });

  it.each([
    ["supabase/history/nik/apply/preview-merge-undo.sql", "supabase/history/nik/apply/prod-merge-undo.sql"],
    ["supabase/history/nik/checks/preview-merge-undo.sql", "supabase/history/nik/checks/prod-merge-undo.sql"],
  ])("%s and %s differ only in the project they are for", (preview, prod) => {
    const strip = (text: string) => text
      .split("\n").slice(1).join("\n")
      .replaceAll("feedbox-preview", "PROJECT").replaceAll("feedbox-prod", "PROJECT")
      .replaceAll("preview-merge-undo", "FILE").replaceAll("prod-merge-undo", "FILE")
      .replace(/^-- Run once[\s\S]*?\n--\n/m, "");
    expect(strip(read(prod))).toBe(strip(read(preview)));
  });
});

describe("the CT1 migration (messages to the owner)", () => {
  const path = "supabase/migrations/20261119120000_messages.sql";
  const migration = read(path);
  const lines = migration.split("\n");
  const first = lines.findIndex((l) => l !== "" && !l.startsWith("--"));
  const body = lines.slice(first).join("\n").trimEnd();

  it("is exactly the reviewed file (task CT1), never edited after it has run on feedbox-preview", () => {
    expect(createHash("sha256").update(migration).digest("hex"))
      .toBe("72290960b3767ff522a7c32d3c3e23315424dde3cab361de39957bff3ed7f3cb");
  });

  it("stores no email: the table has no email column, and only board_messages reads auth.users", () => {
    const table = body.match(/create table public\.messages \([\s\S]*?\n\);/)?.[0];
    expect(table).toBeDefined();
    expect(table).not.toMatch(/mail/i);
    expect(body).not.toMatch(/@/);
    const functions = body.split(/\ncreate (?:or replace )?function /).slice(1);
    const readers = functions.filter((f) => f.includes("auth.users")).map((f) => f.slice(0, f.indexOf("(")));
    expect(readers).toEqual(["public.board_messages"]);
  });

  it.each(["preview", "prod"])("supabase/history/nik/apply/%s-messages.sql runs the migration's statements word for word", (project) => {
    const pasted = read(`supabase/history/nik/apply/${project}-messages.sql`);
    const between = pasted.match(/-- migration:begin\n([\s\S]*?)\n-- migration:end/)?.[1];
    expect(between).toBe(body);
  });

  it.each(["preview", "prod"])("supabase/history/nik/apply/%s-messages.sql uses the fingerprint block of the checks word for word and expects v1 + O2 + F6a", (project) => {
    const shared = read("supabase/history/nik/checks/prod-board.sql").match(/-- shared:fingerprint:begin[\s\S]*?-- shared:fingerprint:end/)?.[0];
    expect(shared).toBeDefined();
    const text = read(`supabase/history/nik/apply/${project}-messages.sql`);
    expect(text).toContain(shared!);
    expect(text).toContain("'081ca51dd5b60c7b98cf8a6309584fb0'");
  });

  it.each(["preview", "prod"])("supabase/history/nik/checks/%s-messages.sql expects v1 + O2 + F6a + CT1", (project) => {
    expect(read(`supabase/history/nik/checks/${project}-messages.sql`)).toContain("'f48a2386ba60d5b8353cc684891bdc25'");
  });

  it.each([
    ["supabase/history/nik/apply/preview-messages.sql", "supabase/history/nik/apply/prod-messages.sql"],
    ["supabase/history/nik/checks/preview-messages.sql", "supabase/history/nik/checks/prod-messages.sql"],
  ])("%s and %s differ only in the project they are for", (preview, prod) => {
    const strip = (text: string) => text
      .split("\n").slice(1).join("\n")
      .replaceAll("feedbox-preview", "PROJECT").replaceAll("feedbox-prod", "PROJECT")
      .replaceAll("preview-messages", "FILE").replaceAll("prod-messages", "FILE")
      .replace(/^-- Run once[\s\S]*?\n--\n/m, "");
    expect(strip(read(prod))).toBe(strip(read(preview)));
  });
});

describe("the OSF3 migration (a message sent twice is stored once)", () => {
  const path = "supabase/migrations/20261206130000_message_key.sql";
  const migration = read(path);
  const lines = migration.split("\n");
  const first = lines.findIndex((l) => l !== "" && !l.startsWith("--"));
  const body = lines.slice(first).join("\n").trimEnd();
  const shared = read("supabase/history/nik/checks/prod-board.sql").match(/-- shared:fingerprint:begin[\s\S]*?-- shared:fingerprint:end/)?.[0];

  it("is exactly the reviewed file (task OSF3), never edited after it has run on feedbox-preview", () => {
    expect(createHash("sha256").update(migration).digest("hex"))
      .toBe("9b017d9d70c5ed2c3e372a6406b42b8f8c5e99661a54085cff4d8e527708a5a9");
  });

  it("only adds: a nullable column, its unique index and the right to write it; no row, policy or function changes", () => {
    expect(body).toContain("alter table public.messages add column client_key uuid;");
    // The column may stay empty: no NOT NULL on it (the index's "where client_key is not null" is fine).
    expect(body.replace("where client_key is not null", "")).not.toMatch(/not null|drop |update |delete |create (or replace )?function|policy|revoke/i);
    expect(body).not.toMatch(/@/);
  });

  it.each(["preview", "prod"])("supabase/history/nik/apply/%s-message-key.sql runs the migration's statements word for word", (project) => {
    const pasted = read(`supabase/history/nik/apply/${project}-message-key.sql`);
    const between = pasted.match(/-- migration:begin\n([\s\S]*?)\n-- migration:end/)?.[1];
    expect(between).toBe(body);
  });

  it.each(["preview", "prod"])("supabase/history/nik/apply/%s-message-key.sql uses the fingerprint block of the checks word for word and expects v1 + O2 + F6a + CT1", (project) => {
    expect(shared).toBeDefined();
    const text = read(`supabase/history/nik/apply/${project}-message-key.sql`);
    expect(text).toContain(shared!);
    expect(text).toContain("'f48a2386ba60d5b8353cc684891bdc25'");
  });

  it.each(["preview", "prod"])("supabase/history/nik/checks/%s-message-key-before.sql expects CT1, and %s-message-key.sql expects CT1 + OSF3", (project) => {
    expect(read(`supabase/history/nik/checks/${project}-message-key-before.sql`)).toContain("a.md5 = 'f48a2386ba60d5b8353cc684891bdc25',");
    expect(read(`supabase/history/nik/checks/${project}-message-key.sql`)).toContain("a.md5 = 'a01d78c29d5444433731cd96ae51e616',");
  });

  it.each([
    ["supabase/history/nik/apply/preview-message-key.sql", "supabase/history/nik/apply/prod-message-key.sql"],
    ["supabase/history/nik/checks/preview-message-key-before.sql", "supabase/history/nik/checks/prod-message-key-before.sql"],
    ["supabase/history/nik/checks/preview-message-key.sql", "supabase/history/nik/checks/prod-message-key.sql"],
  ])("%s and %s differ only in the project they are for", (preview, prod) => {
    const strip = (text: string) => text
      .split("\n").slice(1).join("\n")
      .replaceAll("feedbox-preview", "PROJECT").replaceAll("feedbox-prod", "PROJECT")
      .replaceAll("preview-message-key", "FILE").replaceAll("prod-message-key", "FILE")
      .replace(/^-- Run once[\s\S]*?\n--\n/m, "");
    expect(strip(read(prod))).toBe(strip(read(preview)));
  });
});

describe("the OSF4c migration (an idea or a comment posted twice is stored once)", () => {
  const path = "supabase/migrations/20261208120000_post_key.sql";
  const migration = read(path);
  const lines = migration.split("\n");
  const first = lines.findIndex((l) => l !== "" && !l.startsWith("--"));
  const body = lines.slice(first).join("\n").trimEnd();
  const shared = read("supabase/history/nik/checks/prod-board.sql").match(/-- shared:fingerprint:begin[\s\S]*?-- shared:fingerprint:end/)?.[0];

  it("is exactly the reviewed file (task OSF4c), never edited after it has run on feedbox-preview", () => {
    expect(createHash("sha256").update(migration).digest("hex"))
      .toBe("eca3f43a779cc096b9774e38c3059b6a7a3f651ac656643e3c329a1a5e6d33eb");
  });

  it("only adds: two nullable columns, their unique indexes and the right to write them; no row, policy or function changes", () => {
    expect(body).toContain("alter table public.ideas add column client_key uuid;");
    expect(body).toContain("alter table public.comments add column client_key uuid;");
    // The columns may stay empty: no NOT NULL on them (the indexes' "where client_key is not null" is fine).
    expect(body.replaceAll("where client_key is not null", "")).not.toMatch(/not null|drop |update |delete |create (or replace )?function|policy|revoke/i);
    expect(body).not.toMatch(/@/);
  });

  it.each(["preview", "prod"])("supabase/history/nik/apply/%s-post-key.sql runs the migration's statements word for word", (project) => {
    const pasted = read(`supabase/history/nik/apply/${project}-post-key.sql`);
    const between = pasted.match(/-- migration:begin\n([\s\S]*?)\n-- migration:end/)?.[1];
    expect(between).toBe(body);
  });

  it.each(["preview", "prod"])("supabase/history/nik/apply/%s-post-key.sql uses the fingerprint block of the checks word for word and expects v1 + O2 + F6a + CT1 + OSF3", (project) => {
    expect(shared).toBeDefined();
    const text = read(`supabase/history/nik/apply/${project}-post-key.sql`);
    expect(text).toContain(shared!);
    expect(text).toContain("is distinct from 'a01d78c29d5444433731cd96ae51e616'");
  });

  it.each(["preview", "prod"])("supabase/history/nik/checks/%s-post-key.sql expects every migration, up to OSF4c", (project) => {
    expect(read(`supabase/history/nik/checks/${project}-post-key.sql`)).toContain("a.md5 = '37daea372fd006a449cce6ce0507263d',");
  });

  it.each([
    ["supabase/history/nik/apply/preview-post-key.sql", "supabase/history/nik/apply/prod-post-key.sql"],
    ["supabase/history/nik/checks/preview-post-key.sql", "supabase/history/nik/checks/prod-post-key.sql"],
  ])("%s and %s differ only in the project they are for", (preview, prod) => {
    const strip = (text: string) => text
      .split("\n").slice(1).join("\n")
      .replaceAll("feedbox-preview", "PROJECT").replaceAll("feedbox-prod", "PROJECT")
      .replaceAll("preview-post-key", "FILE").replaceAll("prod-post-key", "FILE")
      .replace(/^-- Run once[\s\S]*?\n--\n/m, "");
    expect(strip(read(prod))).toBe(strip(read(preview)));
  });

  it("the new scripts in the history folder name their own paths in their headers", () => {
    for (const f of ["apply/preview-post-key", "apply/prod-post-key", "checks/preview-post-key", "checks/prod-post-key"]) {
      expect(read(`supabase/history/nik/${f}.sql`).split("\n")[0]).toMatch(new RegExp(`^-- supabase/history/nik/${f}\\.sql \\| `));
    }
  });
});

describe("the EDIT1 migration (an idea's title and details can be edited)", () => {
  const path = "supabase/migrations/20261209180000_edit_idea.sql";
  const migration = read(path);
  const lines = migration.split("\n");
  const first = lines.findIndex((l) => l !== "" && !l.startsWith("--"));
  const body = lines.slice(first).join("\n").trimEnd();
  const shared = read("supabase/history/nik/checks/prod-board.sql").match(/-- shared:fingerprint:begin[\s\S]*?-- shared:fingerprint:end/)?.[0];

  it("is exactly the reviewed file (task EDIT1), never edited after it has run on feedbox-preview", () => {
    expect(createHash("sha256").update(migration).digest("hex"))
      .toBe("6f1f7c9edc5313bec125ad55e5afbea827cb6fed27452515047baa651a33cd39");
  });

  it("only adds: one nullable column, one function and the right to call it; no row, policy or table right changes", () => {
    expect(body).toContain("alter table public.ideas add column edited_at timestamptz;");
    expect(body).toContain("create function public.edit_idea(p_idea_id bigint, p_title text, p_body text)");
    expect(body).toContain("security definer\nset search_path = ''");
    expect(body).toContain("revoke all on function public.edit_idea(bigint, text, text) from public, anon, authenticated;");
    expect(body).toContain("grant execute on function public.edit_idea(bigint, text, text) to authenticated;");
    // The only update is the function's own, of title, body and edited_at; no grant on a table, no policy, no drop.
    expect(body.match(/\bupdate public\.ideas\b/g)).toHaveLength(1);
    expect(body).toContain("set title = v_title, body = v_body, edited_at = now()");
    expect(body).not.toMatch(/not null default|drop |delete |policy|grant (select|insert|update|delete)|on table|create or replace/i);
    expect(body).not.toMatch(/@/);
  });

  it.each(["preview", "prod"])("supabase/history/nik/apply/%s-edit-idea.sql runs the migration's statements word for word", (project) => {
    const pasted = read(`supabase/history/nik/apply/${project}-edit-idea.sql`);
    const between = pasted.match(/-- migration:begin\n([\s\S]*?)\n-- migration:end/)?.[1];
    expect(between).toBe(body);
  });

  it.each(["preview", "prod"])("supabase/history/nik/apply/%s-edit-idea.sql uses the fingerprint block of the checks word for word and expects v1 + O2 + F6a + CT1 + OSF3 + OSF4c", (project) => {
    expect(shared).toBeDefined();
    const text = read(`supabase/history/nik/apply/${project}-edit-idea.sql`);
    expect(text).toContain(shared!);
    expect(text).toContain("is distinct from '37daea372fd006a449cce6ce0507263d'");
  });

  it.each(["preview", "prod"])("supabase/history/nik/checks/%s-edit-idea.sql expects every migration, up to EDIT1", (project) => {
    expect(read(`supabase/history/nik/checks/${project}-edit-idea.sql`)).toContain("a.md5 = '002f7c06c86e81f1e646401d67a4d054',");
  });

  it.each([
    ["supabase/history/nik/apply/preview-edit-idea.sql", "supabase/history/nik/apply/prod-edit-idea.sql"],
    ["supabase/history/nik/checks/preview-edit-idea.sql", "supabase/history/nik/checks/prod-edit-idea.sql"],
  ])("%s and %s differ only in the project they are for", (preview, prod) => {
    const strip = (text: string) => text
      .split("\n").slice(1).join("\n")
      .replaceAll("feedbox-preview", "PROJECT").replaceAll("feedbox-prod", "PROJECT")
      .replaceAll("preview-edit-idea", "FILE").replaceAll("prod-edit-idea", "FILE");
    expect(strip(read(prod))).toBe(strip(read(preview)));
  });

  it("the new scripts in the history folder name their own paths in their headers", () => {
    for (const f of ["apply/preview-edit-idea", "apply/prod-edit-idea", "checks/preview-edit-idea", "checks/prod-edit-idea"]) {
      expect(read(`supabase/history/nik/${f}.sql`).split("\n")[0]).toMatch(new RegExp(`^-- supabase/history/nik/${f}\\.sql \\| `));
    }
  });
});

describe("task F6: Nik as an owner on feedbox-preview, and removing a person on request", () => {
  const shared = read("supabase/history/nik/checks/prod-board.sql").match(/-- shared:fingerprint:begin[\s\S]*?-- shared:fingerprint:end/)?.[0];

  // owner-nik.sql ran on feedbox-preview before task F6a, so it expects the v1 + O2
  // fingerprint. The removal template must work on the database as it is now: v1 + O2 + F6a + CT1,
  // before and after the OSF3 migration (task OSF3: it accepts both fingerprints), and after OSF4c (task OSF4c).
  it.each([
    ["supabase/history/nik/preview/owner-nik.sql", "ea60181fdd11e237aa19ee5d6d6c186d"],
    ["supabase/history/nik/people/remove-person.sql", "f48a2386ba60d5b8353cc684891bdc25"],
    ["supabase/history/nik/checks/person-removal.sql", "f48a2386ba60d5b8353cc684891bdc25"],
    ["supabase/history/nik/people/remove-person.sql", "a01d78c29d5444433731cd96ae51e616"],
    ["supabase/history/nik/checks/person-removal.sql", "a01d78c29d5444433731cd96ae51e616"],
    ["supabase/history/nik/people/remove-person.sql", "37daea372fd006a449cce6ce0507263d"],
    ["supabase/history/nik/checks/person-removal.sql", "37daea372fd006a449cce6ce0507263d"],
    ["supabase/history/nik/people/remove-person.sql", "002f7c06c86e81f1e646401d67a4d054"],
    ["supabase/history/nik/checks/person-removal.sql", "002f7c06c86e81f1e646401d67a4d054"],
  ])("%s uses the fingerprint block of the checks word for word, and expects the fingerprint %s", (path, fingerprint) => {
    expect(shared).toBeDefined();
    const text = read(path);
    expect(text).toContain(shared!);
    expect(text).toContain(`'${fingerprint}'`);
  });

  // A copy for one request may change only the lines between "request:begin" and "request:end".
  const outsideRequest = (text: string) =>
    text.split("\n").slice(1).join("\n").replace(/-- request:begin[\s\S]*?-- request:end/, "-- request")
      .replace(/-- end of [^\n]+\n$/, "");

  it("the templates hold no request: no project and the empty id", () => {
    for (const path of ["supabase/history/nik/people/remove-person.sql", "supabase/history/nik/checks/person-removal.sql"]) {
      const block = read(path).match(/-- request:begin[\s\S]*?-- request:end/)?.[0] ?? "";
      expect(block).toContain("'none'");
      expect(block).toContain("'00000000-0000-0000-0000-000000000000'");
    }
  });

  it("every copy for one request differs from its template only inside the block \"request\"", () => {
    const copies = pastedSqlFiles(root).filter((f) =>
      (/^supabase\/history\/nik\/people\/remove-.+\.sql$/.test(f) && f !== "supabase/history/nik/people/remove-person.sql") ||
      (/^supabase\/history\/nik\/checks\/person-removal-.+\.sql$/.test(f)));
    for (const copy of copies) {
      const template = copy.startsWith("supabase/history/nik/people/") ? "supabase/history/nik/people/remove-person.sql" : "supabase/history/nik/checks/person-removal.sql";
      expect(outsideRequest(read(copy)), copy).toBe(outsideRequest(read(template)));
      // The request names a person by user id, never by an email address (this repository is public).
      expect(read(copy).match(/-- request:begin[\s\S]*?-- request:end/)?.[0] ?? "", copy).not.toMatch(/@/);
    }
  });
});

describe("the set-up scripts for a new installer (tasks OSF2 and OSF2b)", () => {
  const changing = ["project-marker", "board", "first-owner", "remove-person"].map((n) => `supabase/setup/${n}.sql`);
  const all = pastedSqlFiles(root).filter((f) => f.startsWith("supabase/setup/"));
  const shared = read("supabase/history/nik/checks/prod-board.sql").match(/-- shared:fingerprint:begin[\s\S]*?-- shared:fingerprint:end/)?.[0];
  const valuesBlock = (text: string) => text.match(/-- values:begin[\s\S]*?-- values:end/)?.[0];

  it("are the four scripts and their four checks", () => {
    expect(all).toEqual([
      "supabase/setup/board-check.sql", "supabase/setup/board.sql",
      "supabase/setup/first-owner-check.sql", "supabase/setup/first-owner.sql",
      "supabase/setup/project-marker-check.sql", "supabase/setup/project-marker.sql",
      "supabase/setup/remove-person-check.sql", "supabase/setup/remove-person.sql",
    ]);
  });

  it.each(all)("%s takes its values in one block \"values\", empty in the repository", (path) => {
    const block = valuesBlock(read(path));
    expect(block).toBeDefined();
    // Every value is the empty string '': the repository holds nobody's values.
    const literals = block!.split("\n").filter((l) => !l.trimStart().startsWith("--")).join("\n")
      .replace(/--[^\n]*/g, "").match(/'(?:[^']|'')*'/g) ?? [];
    expect(literals.length).toBeGreaterThan(0);
    expect(literals.every((l) => l === "''")).toBe(true);
    // The block is the first thing after the header comment, before any other code.
    const text = read(path);
    expect(text.indexOf("-- values:begin")).toBeLessThan(text.search(/\n(if|select|insert|create|  -- 1\.)/));
  });

  it.each(changing)("%s is ONE do-block", (path) => {
    const code = read(path).split("\n").filter((l) => !l.trimStart().startsWith("--")).join("\n").trim();
    expect(code).toMatch(/^do \$(\w+)\$\n[\s\S]*\nend;\n\$\1\$;$/);
  });

  it.each(["board", "first-owner", "remove-person"])("supabase/setup/%s.sql uses the fingerprint block of the checks word for word and expects every migration (after EDIT1)", (name) => {
    expect(shared).toBeDefined();
    const text = read(`supabase/setup/${name}.sql`);
    expect(text).toContain(shared!);
    expect(text).toContain("is distinct from '002f7c06c86e81f1e646401d67a4d054'");
  });

  it("supabase/setup/remove-person.sql and its check also accept the database before EDIT1, so an installation can remove a person before applying it", () => {
    expect(read("supabase/setup/remove-person.sql")).toContain("and v_md5 is distinct from '37daea372fd006a449cce6ce0507263d'");
    expect(read("supabase/setup/remove-person-check.sql")).toContain("a.md5 in ('002f7c06c86e81f1e646401d67a4d054', '37daea372fd006a449cce6ce0507263d'),");
  });

  it.each(["board-check", "first-owner-check"])("supabase/setup/%s.sql expects every migration (after EDIT1)", (name) => {
    expect(read(`supabase/setup/${name}.sql`)).toContain("a.md5 = '002f7c06c86e81f1e646401d67a4d054',");
  });

  it.each(all)("%s holds none of Nik's values", (path) => {
    expect(read(path)).not.toMatch(/feedbox-(preview|prod)|Nikolaj|Nik I\.|congral|pactresearch|triad-feedbox-delta|adriatic/i);
  });

  // Task OSF2b: the general removal template removes exactly what Nik's removes, and shows no personal data.
  it("remove-person.sql removes the person the same way as Nik's template: one delete from auth.users, the rest by cascade", () => {
    const deletes = (path: string) => read(path).match(/\bdelete from [^;]+;/g);
    expect(deletes("supabase/setup/remove-person.sql")).toEqual(["delete from auth.users u where u.id = v_id;"]);
    expect(deletes("supabase/history/nik/people/remove-person.sql")).toEqual(["delete from auth.users u where u.id = v_person;"]);
    // The same two refusals before the delete: an owner, and ideas by others merged into theirs.
    for (const path of ["supabase/setup/remove-person.sql", "supabase/history/nik/people/remove-person.sql"]) {
      expect(read(path)).toContain("from public.board_owners o where o.user_id = ");
      expect(read(path)).toContain("from public.ideas m join public.ideas i on i.id = m.merged_into_id");
    }
  });

  it.each(["remove-person", "remove-person-check"])("supabase/setup/%s.sql never reads or shows a name or an email address", (name) => {
    // The shared blocks are left out: the counts block counts the Lumen test people by their address domain.
    const code = read(`supabase/setup/${name}.sql`).replace(/-- shared:(\w+):begin[\s\S]*?-- shared:\1:end/g, "")
      .split("\n").filter((l) => !l.trimStart().startsWith("--")).join("\n");
    expect(code).not.toMatch(/display_name|\.email\b|raw_user_meta_data/);
  });
});
