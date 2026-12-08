**What this changes, and why**

**How it was tested**

- [ ] `lint`, `typecheck`, `unit`, `db` and `e2e` pass.
- [ ] New behaviour has its test.
- [ ] A rule in `docs/INVARIANTS.md` that this touches is still true, with its tests.
- [ ] A database change is one new migration (no released migration edited), and the set-up scripts know the new fingerprint.
- [ ] Nothing secret: no key, no password, no `.env.local`, no person's email address.
