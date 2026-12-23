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

The Flutter build keeps the legacy package ID (`mymovo.mypp`). It installs as an update and opens the existing database, photos and settings in place. `test/core/frozen_identifiers_test.dart` guards this.

## Legacy React Native app

```sh
cd legacy-rn
npm install
npm run start      # or: npm run android / npm run ios
npm test           # Jest; needs Node 24
```

See [`legacy-rn/AGENTS.md`](legacy-rn/AGENTS.md).

## License

See [LICENSE](LICENSE).
