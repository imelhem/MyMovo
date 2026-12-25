# MyMovo

MOVE SMARTER. MANAGE EASIER.

MyMovo is a local-first vehicle and fleet operations app. It tracks vehicles and equipment, fuel and charging, expenses, maintenance, reminders, routes, income, drivers, meter readings, insurance and checklist runs, with no remote backend.

> **Migration in progress.** The app is being rewritten in Flutter at the repo root. The shipped React Native (Expo) app now lives in [`legacy-rn/`](legacy-rn/) and receives hotfixes only.
> Progress: [`docs/migration/TRACKER.md`](docs/migration/TRACKER.md) · Plan: [`docs/FLUTTER_MIGRATION_PLAN.md`](docs/FLUTTER_MIGRATION_PLAN.md)

## Repository layout

```text
lib/                 Flutter app
  app/               bootstrap, router (every legacy route), shell, theme, providers
  data/db/           drift database; schema.drift is the legacy vehico.db schema
  data/legacy/       readers for data the React Native app left on the device
  l10n/              ARB files (en, ar, es, ru), generated from the legacy strings
assets/              fonts, brand images, legacy seed rows
test/                Dart tests; test/fixtures/legacy/ is exported from the legacy app
tool/                migration tools (i18n converter, key map, report)
docs/                behaviour reference (SCREENS, DATA_FUNCTIONS, UI_FUNCTIONS), plan, tracker
legacy-rn/           the shipped Expo SDK 57 app (reference and hotfixes)
```

## Flutter app

Requirements: Flutter 3.50.1 (Dart 3.14).

```sh
flutter pub get
dart run build_runner build      # drift code
flutter gen-l10n                 # localizations
flutter run
flutter analyze && flutter test
```

To test Pro features without a store purchase (iOS has none), add `--dart-define=MYMOVO_FORCE_PRO=true` to a debug or profile build, e.g. `flutter run --profile --dart-define=MYMOVO_FORCE_PRO=true`. Release builds ignore it.

The Flutter build keeps the legacy package ID (`mymovo.mypp`). It installs as an update and opens the existing database, photos and settings in place. `test/core/frozen_identifiers_test.dart` guards this.

## Legacy React Native app

```sh
cd legacy-rn
npm install
npm run start      # or: npm run android / npm run ios
npm test           # Jest; needs Node 24
```

See [`legacy-rn/AGENTS.md`](legacy-rn/AGENTS.md).

## Open items that need the owner

The migration code is done (phases 1–6 in the [tracker](docs/migration/TRACKER.md)). What remains cannot be finished from the code alone. Agents: work around these rather than guessing an answer, and tell the owner when a task depends on one.

**Devices, accounts and credentials**

- Release signing: put `.credentials/android/signing.json` and its keystore in place (gitignored). Until then release builds are unsigned.
- Install the Flutter build over the RN app on a real phone with real data (done only on the emulator so far).
- Garage dashboard performance against the RN app on a low-end Android phone (phase 0 exit criterion).
- Pro entitlement and AdMob/UMP consent surviving the update (needs a Play-enabled device and the RevenueCat sandbox).
- Home-screen widgets placed under the RN app surviving the update, and the full upgrade matrix over RN 1.0.16 (code 23) and the release before it. A real update over the Play-signed RN app needs the Play signing key.

**Decisions**

- Crash reporting: Sentry or Crashlytics, wired before beta.
- Web target: drop or defer.
- iOS: it has never shipped, so decide whether the first iOS release is a new app (no data to carry over).
- PINs are stored in plain text in `users.pin`: hash them on first Flutter launch (a rollback build must still read them), or wait until the rollout completes.
- Role checks exist only in the UI: decide whether to enforce them in the repositories too.
- Known data quirks in `docs/DATA_FUNCTIONS.md` (e.g. `deleteDriver` leaves `incomes.driver_id`): preserved for now, fix after the migration.
- The 103 strings legacy never translated were translated on `ux/foundations` (2026-12-25, `lib/l10n/flutter_only_strings.json`), along with display labels for the seeded English list values. They were written by an agent: have a native speaker review the Arabic, Spanish and Russian before release.

## License

See [LICENSE](LICENSE).
