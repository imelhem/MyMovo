# Encrypted Backup & Restore — Phase 1

Additive upgrade of the existing JSON backup system. No changes to the
reporting engine, repositories, maintenance schedules, insurance module, fuel
module, or authorization system.

---

## # Files To Create

None. This phase extended the existing backup module; no new source files were
needed. (The OUTPUT doc itself is this file.)

## # Files To Modify

| File | Change |
| --- | --- |
| `src/backup/tables.ts` | Added `maintenance_schedules` and `insurance_policies` to the manifest with `optional: true`; `REQUIRED_TABLES` now filters to non-optional tables |
| `src/backup/index.ts` | Extracted `parseEnvelope()` (structure/version/cipher checks without decrypting); new `inspectBackup(uri)`; `parseBackupFile` now raises `password_required` for encrypted files opened with no password; payload migrations run before the structural check so v0 files actually upgrade; validation warns (`missing_optional_table`) instead of failing when an optional table is absent |
| `src/app/backup.tsx` | Import is now two-step: pick → inspect (auto-detect + metadata card) → password only if encrypted → restore; export status line shows size · date · app version; picked file can be discarded |
| `src/locales/{en,es,ar,ru}/backup.json` | New keys: `import.confirm`, `import.discard`, `import.appVersion`, `import.encryptedHint`, `status.inspecting`, `status.passwordRequired`, `errors.password_required` (parity: 46/46 in all four languages) |
| `test/integration/backup/restore.test.ts` | 15 new tests (see Test Plan); header comment updated from "19-table manifest" |

Untouched, as required: `src/reports/**`, `src/db/**` repositories (only the
already-existing migration script, unchanged this phase), insurance/fuel/auth
modules.

## # Backup Format

A `.mymovo` file is one UTF-8 JSON document. Two envelope shapes:

**Standard JSON (A):**
```json
{
  "formatVersion": 1,
  "appVersion": "1.0.0",
  "createdAt": "2026-10-10T12:00:00.000Z",
  "encrypted": false,
  "payload": { "schema": {...}, "tables": {...}, "attachments": { "files": [] } }
}
```

**Encrypted (B):**
```json
{
  "formatVersion": 1,
  "appVersion": "1.0.0",
  "createdAt": "2026-10-10T12:00:00.000Z",
  "encrypted": true,
  "algorithm": "AES-256-GCM",
  "kdf": "PBKDF2-HMAC-SHA256",
  "iterations": 600000,
  "salt": "<base64 16 bytes>",
  "iv": "<base64 12 bytes>",
  "ciphertext": "<base64 ciphertext‖16-byte tag>"
}
```

- `formatVersion` + `appVersion` + `createdAt` stay in the clear in BOTH
  shapes so the import screen can show metadata before a password is typed;
  only the payload (all user data) is sealed.
- No decrypted payload is ever written to disk; decryption exists only in
  memory inside `parseBackupFile`.
- `attachments.files` is always empty in v1 — attachment **metadata**
  (column values like `photo_uri` / `attachments`) is exported, binaries are not.
- **Database coverage:** every manifest table, including `vehicles`,
  `fuel_logs`, `expenses`, `maintenance_records`, `maintenance_schedules`,
  `insurance_policies`, `reminders`, `routes`, `readings`, `drivers`,
  `incomes`, `app_settings` (+ `users`, `data_lists`, `vehicle_drivers`,
  checklists, expense/maintenance items). There is no separate `settings`
  table in this schema; user settings live in `app_settings`, which is
  covered.

**Versioning (migration-ready v1/v2/v3):** `BACKUP_FORMAT_VERSION` + the
`UPGRADERS` registry in `src/backup/index.ts`. Import upgrades older payloads
step-by-step (v0→v1→…); a file from a NEWER format is refused
(`unsupported_version`), never guessed at. Adding v2/v3 = one registry entry +
one constant bump; migrations now run *before* the structural check so a
pre-`tables`-wrapper payload actually reaches its upgrader.

## # Encryption Design

`src/backup/crypto.ts` (unchanged this phase, verified against spec):

- **Cipher:** AES-256-GCM via `@noble/ciphers` (audited pure JS — identical
  on Android/iOS/web, so a file written on one platform restores on another).
- **KDF:** PBKDF2-HMAC-SHA256, **600,000 iterations** (OWASP floor), 32-byte
  key. Encryption refuses to run below that floor; decryption refuses files
  that claim fewer.
- **salt** 16 random bytes, **iv** 12 random bytes — both from
  `expo-crypto` CSPRNG, fresh per export. The 16-byte GCM auth tag is
  appended to the ciphertext and authenticated on decrypt.
- Wrong password and tampered file are deliberately indistinguishable
  (`decrypt_failed`) — no oracle.
- New: opening an encrypted file with **no** password yields the distinct
  `password_required` code so the UI prompts instead of claiming a wrong
  password.

## # Restore Workflow

```
pick file → inspectBackup()          envelope only: formatVersion, appVersion,
                                     createdAt, encrypted?, sizeBytes
  ├─ corrupt / future version        ABORT here, before any password prompt
  ├─ encrypted && no password        show metadata card + password field,
  │                                   Restore button disabled until entered
  └─ user taps Restore
        → parseBackupFile()          decrypt + authenticate + migrate payload
        → validatePayload()          abort on any error, nothing written
        → createSafetyBackup()       snapshot of current data (both modes)
        → applyRestore()             ONE transaction
             ├─ REPLACE: wipe tables (children first) → reset AUTOINCREMENT
             │           → insert verbatim, preserving original ids
             └─ MERGE:   per row: remap FKs to local ids → skip if natural
                         key exists (never overwrite) → insert under fresh id
        on failure → transaction rolls back, error names the safety file
```

- **Replace** creates a safety backup first and wipes inside the transaction.
- **Merge** imports *missing records only*; an existing row is skipped and its
  local id is recorded so children still resolve.
- Attachments: metadata columns only, no binary embedding (v1 contract).

## # Validation Workflow

Runs before ANY write (`restoreBackup` and again inside `applyRestore`):

1. **File structure** — valid JSON, object envelope, `encrypted` boolean,
   cipher parameters present when `encrypted: true` (else `corrupt_file`).
2. **formatVersion** — must be a non-negative integer (rejects `1.5`, `-1`,
   `NaN`), ≤ current (else `unsupported_version`).
3. **Required tables** — every non-optional manifest table present and an
   array of rows (else `missing_table`/`invalid_table`, **abort**).
4. **Optional tables** — `insurance_policies` / `maintenance_schedules`
   absent ⇒ warning `missing_optional_table`, import as empty: backups from
   the release before those features still restore.
5. **Payload shape** — rows are objects; missing columns degrade to NULL
   (warning).
6. **Foreign keys** — hard refs dangling ⇒ `dangling_reference`, **abort**;
   soft refs (schema-less like `driver_id`) ⇒ warning, value cleared.
   Warning collection capped at 200 + truncation notice.

Abort on failure ⇒ zero writes; the safety backup is not even taken for an
unparsable file.

## # Test Plan

**479 / 479 passing** (`npm run validate` = typecheck + lint + jest, exit 0).
Baseline 464 retained; **15 new tests** in `test/integration/backup/restore.test.ts`:

| Requirement | Tests |
| --- | --- |
| Encrypted backup tests | (pre-existing: envelope has no payload, no plaintext leak, round-trip at real 600k iterations) |
| Wrong password tests | `decrypt_failed` for wrong password; NEW `password_required` when none given — prompt vs. wrong are distinct codes |
| Restore tests | file round-trip through a real `.mymovo`, encrypted end-to-end, safety backup before import (both modes), missing file |
| Merge tests | never overwrites (insurance premium 450 vs 999), inserts new schedule, skips duplicate; NEW: merge across the new tables |
| Replace tests | wipe + reinstall preserving ids, refuses invalid payload, NEW: old-file replace leaves optional tables empty **with warning** |
| Corrupted backup tests | malformed JSON, missing cipher params, NEW: corrupt file rejected at **pick time** by `inspectBackup` |
| Version validation tests | future version rejected (parse AND inspect), NEW: non-integer versions (`1.5`, `-1`, `NaN`), NEW: v0 migration (tables at payload root upgrades + validates) |
| Auto-detect (NEW) | `inspectBackup` identifies plain vs encrypted **without a password**, reports size/created/appVersion; missing file |
| DB coverage (NEW) | insurance + schedules export/replace round-trip; hard-FK abort on orphaned policy; old-backup missing optional tables validates with warning; missing REQUIRED table still aborts |

Locale parity: `audit-locale-parity.js backup` → 46 keys, 0 missing/extra in
en/es/ar/ru.

## # Rollback Strategy

- **Additive-only design:** every change is inside the backup module + its UI
  + locales + tests. `git checkout` of those five paths restores the previous
  behavior; no schema migration ran this phase (no `database.ts` change), so
  no data migration needs reversing.
- **Format rollback:** files written this phase are `formatVersion: 1` — the
  same version the previous release wrote — so a downgraded app still opens
  them (payload gained two table keys, which old code ignores: `buildPayload`
  is keyed lookup, not strict-schema). Encrypted envelopes are byte-compatible
  (`algorithm`/`kdf`/`iterations` unchanged).
- **Old files survive new app:** optional-table warning means every backup
  ever exported still restores; required-table errors still block genuinely
  broken files.
- **Failure at runtime:** restore is one SQLite transaction; any error rolls
  back and the pre-restore safety backup (`mymovo-safety-*.mymovo`, plain
  JSON) is named in the error so data is never silently lost.
- **Test safety net:** `npm run validate` must stay green at 479/479 before
  shipping; any regression in the forbidden modules would fail their existing
  suites (395 original tests untouched).
