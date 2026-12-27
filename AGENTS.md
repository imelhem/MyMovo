# MyMovo: notes for agents

MyMovo is moving from React Native (Expo) to Flutter. The Flutter app lives at the repo root (Flutter 3.50 / Dart 3.14, `material_ui`, Riverpod 3, drift, go_router, gen-l10n). The shipped Expo app lives in `legacy-rn/`.

- **Progress:** `docs/migration/TRACKER.md`. Update the rows you touch in the same change.
- **App UI redesign:** `docs/ui/UI_BOARD_STATUS.md` holds each design board's status (fully reflected, partial or pending, and why) with board, with-data and empty screenshots. Read it before UI work instead of rechecking screens; after a UI change, regenerate the shots with `sh tool/ui_shots/run.sh` and update the entry with `tool/ui_shots/set_status.py`, alongside the tracker row.
- **Open items that need the owner** (credentials, devices, product decisions): `README.md`, section of that name. Read it before starting release, upgrade-QA, security or translation work, and update it when one is settled.
- **Plan and reasoning:** `docs/FLUTTER_MIGRATION_PLAN.md`. Read the section your task names.
- **Behaviour to port:** `docs/SCREENS.md`, `docs/DATA_FUNCTIONS.md`, `docs/UI_FUNCTIONS.md`, and the legacy source itself.
- **Prior art:** Milleem (`~/Projects/TallyZero`) uses the same stack: drift on-disk migrations, theme extensions, backup format, notifications. Borrow its patterns and snippets.

## Commands

```sh
dart run build_runner build          # after editing lib/data/db/schema.drift or drift tables
flutter gen-l10n                     # after editing lib/l10n/app_*.arb
dart run tool/i18n_to_arb.dart       # re-import strings from legacy-rn (overwrites the ARB files)
flutter analyze                      # must be clean
flutter test
```

## Porting a screen or module

1. Read the legacy file and its tests in `legacy-rn/`. Port the behaviour exactly; record any deliberate change in the tracker's Notes.
2. Strings: look up the ARB id for each legacy `t('ns.key')` in `tool/i18n_key_map.json`. A string legacy lacks goes into `lib/l10n/flutter_only_strings.json` with all four languages, then re-run the importer and `flutter gen-l10n`; strings typed straight into `app_*.arb` are lost on the next import. Arabic layouts must work right to left.
3. Screens: set `status:` in `lib/app/routes.dart` and register the builder in `migratedScreens` in `lib/app/router.dart`. Keep the legacy path, because deep links and the Android widget use it.
4. Port the legacy tests to Dart alongside the code.
5. Sizes: NativeWind's native rem is 14px, so Tailwind classes map through `lib/shared/widgets/tw.dart` (`tw(TwSize...)`, `sp(units)`, `radius*`). Only `[Npx]` classes and RN style/prop numbers (icon `size`, inline `style`) are literal pixels. Colours: a Tailwind `amber` class is the brand colour; JS `palette.amber` is `AppPalette.amber`.

## Data safety rules

The Flutter build installs as an **update** over the RN app and opens the user's existing data in place.

- `test/core/frozen_identifiers_test.dart` guards the package ID `mymovo.mypp`, the scheme `mymovo`, the DB path `<filesDir|Documents>/SQLite/vehico.db`, the photo folders and the AsyncStorage keys. If it fails, undo the rename and leave the test as it is.
- `lib/data/db/schema.drift` is the legacy schema, verbatim, and `test/data/legacy_schema_parity_test.dart` checks it. Change the schema only through a new `onUpgrade` step and a bump of `AppDatabase.latestSchemaVersion`. Until the rollout completes, keep changes additive (new tables, nullable or defaulted columns), so a `legacy-rn` hotfix build can still open the DB.
- On Android the legacy document root is `getApplicationSupportDirectory()` (`filesDir`), not `getApplicationDocumentsDirectory()`.

## legacy-rn

`legacy-rn/` is the reference implementation, plus hotfix-only releases until the Flutter rollout is stable. Edit it only for a hotfix or a migration exporter, such as `legacy-rn/test/migration-export/`. Its own rules are in `legacy-rn/AGENTS.md`.
