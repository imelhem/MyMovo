# MyMovo → Flutter Migration Plan

Status: **in progress** (Phases 0–1 started 2026-12-23, branch `flutter-migration`; Phase 0 emulator results in [`migration/PHASE0_RESULTS.md`](migration/PHASE0_RESULTS.md)) · Progress is tracked in [`migration/TRACKER.md`](migration/TRACKER.md)

**Layout change from the first draft:** the Flutter app lives at the **repo root**, and the React Native app moved to `legacy-rn/` (not `mymovo_flutter/`). Paths below that start with `lib/` are relative to the root.

---

## 0. Read this first: should we do it?

This would be a **full rewrite**, not a port. Nothing in the React Native code runs in Flutter, so the UI, state, data access and platform glue are all rewritten in Dart. What carries over: the SQLite schema and data, the backup format, the translation strings, the assets, the native Android widget, and the product behaviour that `docs/SCREENS.md`, `docs/DATA_FUNCTIONS.md` and `docs/UI_FUNCTIONS.md` describe.

The app works today on Expo SDK 57, so the rewrite has to buy something specific. Good reasons:

- Rendering and performance problems on low-end Android that RN can't fix (heavy dashboards like `(tabs)/index.tsx` and `log-view.tsx`, long timelines, charts).
- Pixel-identical UI on every platform, including RTL Arabic.
- A team that will be stronger in Dart than in TS/RN over the long run.
- Escaping churn from Expo upgrades and config plugins.

Bad reasons: "Flutter is faster" without a profiled bottleneck, or a wish to restructure code that could be refactored in place.

**Recommendation:** run Phase 0 (the 2-week spike) before committing. Go ahead only if the spike proves the three things that can kill the project: (1) the new app opens the **existing on-device `vehico.db` and photos** after an in-place update, (2) it decrypts **existing v1 backups**, and (3) a representative heavy screen measurably beats the RN version.

---

## 1. What we are migrating (inventory)

| Area | Current implementation | Size / notes |
|---|---|---|
| Source | TypeScript, strict | ~228 files, ~52k lines in `src/` |
| Screens | Expo Router, file-based | ~45 routes: `(tabs)` with Garage, Logs, Maintenance, Reports, Settings; root stack forms and modals; `onboarding/*`; `vehicle/[id]` |
| Components | NativeWind/Tailwind | ~45 shared components: sheets, timeline, swipeable rows, segment control, pickers, KPI cards |
| Charts | Custom `react-native-svg` | bar, donut, line, bullet |
| Database | `expo-sqlite`, WAL, foreign keys | **27 tables**; idempotent "create if missing / add missing column" migrations; **no `user_version`**; seeding (lists, Owner user, checklist templates) |
| Domain logic | `src/db/*`, `src/reports/*`, `src/utils/*` | Reports (general, refueling, expense, income, route, service, reading), maintenance schedule engine, log validation, odometer sync, reminder recurrence, duplicate detection |
| Backup | `src/backup/*` | AES-256-GCM, PBKDF2-HMAC-SHA256 at **600,000** iterations, 16-byte salt, 12-byte IV, format v1; native folder store and a web IndexedDB store |
| i18n | i18next JSON | en, ar (RTL), es, ru; ~10 namespaces (common has ~370 keys, maintenance ~870) |
| Settings/session | React context, AsyncStorage | `app_language`, onboarding key; `app_settings` table; local roles; PIN lock; device-owner (biometric) auth |
| Notifications | `expo-notifications` | Android channel `reminders`; immediate and scheduled reminders; refuelling notifications |
| Monetization | `react-native-google-mobile-ads` (with UMP consent), `react-native-purchases` (RevenueCat) | Android only |
| Android widget | Config plugin `with-vehicle-widget.js` | `.widget.VehicleWidgetProvider` and `.widget.QuickLogWidgetProvider`; open the app through intents and deep links handled by `src/lib/widget-navigation.ts` |
| Build config | `with-android-play-compliance.js` | R8 minify/shrink, local signing from `.credentials/android/signing.json`, system bar cleanup |
| Files | `expo-file-system`, image picker, `expo-print`, sharing | `Paths.document/vehicle-photos`, `Paths.document/attachments`, PDF report export |
| Web | react-native-web | Has `.web.ts` variants for backup store, photos, PDFs and attachments |
| Tests | Jest | **88 test files**: unit (reports, db, backup, utils, hooks, i18n, ads, purchases) and integration (migrations, authz, backup restore, notifications, onboarding) |
| Identity | `mymovo.mypp`, scheme `mymovo` | **Must stay the same** so the Flutter build installs as an update over the existing app |

Don't port the stray files: `*.backup`, `*.backup2`, `*.tsx.new`, `reading-form.backup.tsx`, `ui-stress.tsx` (unless it's still used for QA), and `src/graphify-out`.

---

## 2. Target stack (package mapping)

| Concern | Current | Flutter choice | Why / notes |
|---|---|---|---|
| Language | TS 6 | Dart 3 (null-safe, records, sealed classes) | |
| Routing | expo-router | **go_router** (route registry in `lib/app/routes.dart`, legacy URLs unchanged) | Supports nested shells (tabs), modals, redirect guards (App Lock) and deep links from the widget |
| State | Context + local `useState`/`useFocusEffect` | **Riverpod 2** (`riverpod_generator`) | Providers replace `SettingsProvider`, `SessionProvider`, Ads and Purchases contexts. Use `StreamProvider` on Drift queries so screens refresh themselves, which replaces the focus-refresh pattern |
| Database | expo-sqlite | **drift** + `sqlite3_flutter_libs` | Typed queries, reactive streams, a migration API and in-memory tests. Must open the **existing** file (see §4) |
| Key-value | AsyncStorage | `shared_preferences` | Plus a one-time import of the old AsyncStorage values (§4.3) |
| Styling | NativeWind/Tailwind | `ThemeData` + a custom `ThemeExtension` (`AppColors`, `AppSpacing`, `AppRadii`, `AppTypography`) | Generate the token file from `tailwind.config.js` and `src/global.css` |
| Fonts | `@expo-google-fonts/*` | Bundled TTFs (IBM Plex Sans Arabic, IBM Plex Mono, Archivo) in `pubspec.yaml` | Don't use runtime `google_fonts`, because the app must work offline |
| Icons | `@expo/vector-icons`, expo-symbols | `material_symbols_icons` or the same icon set as a font, plus `flutter_svg` for brand SVGs | Keep a mapping table from old icon names to new ones |
| i18n | i18next JSON | **`flutter_localizations` + `intl` + gen-l10n (ARB)** | A conversion script turns `{{var}}` into `{var}` and `_one/_other/...` keys into ICU plurals. Arabic needs zero/one/two/few/many/other |
| Formatting | `src/i18n/formatting.ts`, `utils/format.ts` | `intl` `NumberFormat`/`DateFormat` | Port the logic, and lock behaviour with the existing format tests |
| Charts | custom SVG | **`CustomPainter`** ports of the 4 charts | Gives an exact visual match and full RTL control. Use `fl_chart` only if we accept a new look |
| Gestures/sheets | gesture-handler, reanimated | Built-in `Dismissible`/`flutter_slidable`, `showModalBottomSheet`/`DraggableScrollableSheet`, implicit animations | |
| Image picking | expo-image-picker | `image_picker` | Keep the same permission strings |
| Files | expo-file-system | `path_provider` + `dart:io` | |
| Sharing | expo-sharing | `share_plus` | |
| File pick (restore) | document picker | `file_picker` | |
| PDF reports | expo-print (HTML→PDF) | `pdf` + `printing` | The HTML templates have to be rebuilt as `pdf` widgets. This is the biggest single integration task |
| Notifications | expo-notifications | **`flutter_local_notifications`** + `timezone` + `flutter_timezone` | Reuse channel ID `reminders`. Route on payload. Android 13+ needs the POST_NOTIFICATIONS permission and exact-alarm handling |
| Biometric | expo-local-authentication | `local_auth` | Keep the fail-closed behaviour |
| Localization (device) | expo-localization | `PlatformDispatcher.locales` | |
| Device/app info | expo-device, expo-constants | `device_info_plus`, `package_info_plus` | |
| Crypto | `@noble/ciphers`, `@noble/hashes`, expo-crypto | **`cryptography` + `cryptography_flutter`** | Native PBKDF2/AES-GCM. In pure Dart, 600k iterations would take several seconds |
| Ads | react-native-google-mobile-ads | **`google_mobile_ads`** (includes the UMP consent API) | Same app ID and unit IDs (`src/ads/config.ts`) |
| Purchases | react-native-purchases | **`purchases_flutter`** (RevenueCat) | Same public API key and entitlement IDs. Existing Pro users keep Pro because the entitlement belongs to their Google account |
| Widget | Kotlin providers via config plugin | Keep the **native Kotlin providers** in `android/app/src/main/kotlin/.../widget/`, plus `home_widget` if it needs data pushed | Class names must stay `.widget.VehicleWidgetProvider` and `.widget.QuickLogWidgetProvider`, or widgets users already placed will break |
| Deep links | expo-linking | `app_links` + go_router | Scheme `mymovo` |
| Web browser | expo-web-browser | `url_launcher` | |
| Splash/icons | expo-splash-screen, app.json | `flutter_native_splash`, `flutter_launcher_icons` | Same colours (`#12161A`, `#121519`) and monochrome icon |
| Lint/format | ESLint, Prettier | `very_good_analysis` or `flutter_lints`, `dart format` | |
| Tests | Jest, RNTL | `flutter_test`, `mocktail`, drift in-memory DB, golden tests, `integration_test` | |

---

## 3. Architecture

```
(repo root)
├── legacy-rn/                the shipped Expo app (reference, hotfixes)
├── lib/
│   ├── main.dart                 bootstrap: fonts, l10n, DB open, legacy import, ProviderScope
│   ├── app/
│   │   ├── router.dart           go_router tree, ShellRoute for tabs, lock redirect, deep-link parsing
│   │   ├── theme/                tokens (generated), ThemeExtensions, light/dark/system
│   │   └── l10n/                 ARB files and generated AppLocalizations
│   ├── core/
│   │   ├── db/                   drift database, tables, legacy-compatible migrations, seeds
│   │   ├── format/               money, number, date, unit formatting
│   │   ├── crypto/               backup crypto (format v1)
│   │   ├── files/                photo and attachment storage, path rewriting
│   │   ├── notifications/
│   │   ├── auth/                 roles/permissions (`can()`), PIN, device-owner auth
│   │   └── platform/             ads, purchases, widget bridge
│   ├── features/
│   │   ├── garage/  vehicles/  fuel/  expenses/  maintenance/  reminders/
│   │   ├── schedules/  readings/  routes/  incomes/  drivers/  checklists/
│   │   ├── insurance/  safety_checks/  reports/  history/  logs/
│   │   ├── backup/  settings/  users_lock/  onboarding/  lists/  pro/  about/
│   │   └── each feature: data/ (DAO + repository), domain/ (models, pure logic), ui/ (screens, widgets), providers.dart
│   └── shared/widgets/           ports of src/components/*
├── test/  integration_test/  tool/ (i18n converter, token generator, parity harness)
└── android/  ios/
```

Rules:
- **Pure domain logic** (reports, schedule engine, validation, recurrence, odometer sync, formatting) stays free of Flutter imports. That keeps it fast to test and checkable line by line against the TS.
- Repositories wrap the drift DAOs. UI only talks to providers.
- Each permission check happens once in a repository/use-case guard as well as in the UI. This closes the gap noted in `docs/SCREENS.md` (role checks existed only in UI).
- Multi-step writes (log save, reminder completion, restore) go in drift `transaction()` blocks. Today they aren't atomic.

---

## 4. Data continuity (the critical path)

The Flutter app ships under the same package ID as an **update**. On first launch it must find and keep every user's data.

### 4.1 SQLite file
- expo-sqlite's `defaultDatabaseDirectory` is `filesDir/SQLite` on Android and `Documents/SQLite` on iOS (confirmed in the expo-sqlite source; implemented in `lib/data/db/legacy_location.dart`). **Still to confirm on a real device** (`adb shell run-as mymovo.mypp ls -R files`).
- Flutter gotcha: on Android, `filesDir` is path_provider's `getApplicationSupportDirectory()`. `getApplicationDocumentsDirectory()` is `app_flutter`.
- The legacy Android widget (`legacy-rn/native/vehicle-widget/WidgetRepository.kt`) reads `vehico.db` directly, which is one more reason the path is frozen.
- Open that exact file with drift (`NativeDatabase(File(path))`). If it doesn't exist (fresh install), create it there too, so there's only ever one location.
- WAL mode: open with `PRAGMA journal_mode=WAL` and keep the `-wal`/`-shm` sidecars. Never copy only the main file.

### 4.2 Schema and migrations
- Write the drift table definitions to match the current DDL **exactly**, including column names, types, defaults, FKs with `ON DELETE CASCADE / SET NULL`, and indexes. Generate a schema dump from a real current DB (`sqlite3 vehico.db .schema`) and diff it against `drift_dev schema dump`.
- The current app has **no `user_version`**. Implemented in `lib/data/db/database.dart` and `schema_repair.dart`. `schema.drift` is exported from the real legacy boot. Strategy:
  1. `beforeOpen`: if `user_version == 0` and tables exist, run a port of the current idempotent `initializeDatabase` steps (add missing columns, backfill item tables, migrate legacy drivers, seeds), then set `user_version = 1`.
  2. Every later change is a normal drift step migration (`1 → 2 …`) with `drift_dev` schema snapshots and generated migration tests.
- Keep the seed data and list seed version (`app_settings`) the same, so seeds don't run twice.

### 4.3 AsyncStorage values
- Keys: `app_language` and `vehico_onboarding_completed`. Implemented in `lib/data/legacy/legacy_kv_store.dart`.
- Android AsyncStorage v2 keeps these in the `RKStorage` SQLite DB (`catalystLocalStorage` table). iOS keeps them in `RCTAsyncLocalStorage_V1/manifest.json` under Application Support.
- First launch: a `LegacyKvImporter` reads those values, writes them to `shared_preferences`, and sets an `imported` flag. Fallback: language already mirrors to `app_settings.language`. If the onboarding key is missing but vehicles exist, treat onboarding as done.

### 4.4 Photos and attachments
- The files live in `Documents/vehicle-photos` and `Documents/attachments`. Check whether the DB stores **absolute `file://` URIs**. If it does, rewrite them on first launch (iOS container UUIDs change), or better, store relative paths from now on and resolve them at runtime.

### 4.5 Backups
- Port the backup reader and writer byte for byte: header layout, metadata readable before the password prompt, PBKDF2 600k, AES-GCM, table list from `src/backup/tables.ts`, validation rules and the safety backup before restore.
- **Cross-compatibility gate:** a backup written by the RN app restores in Flutter, and a Flutter backup restores in the RN app. Generate fixture files from the TS code now and commit them as test vectors.

### 4.6 Settings that live outside our code
- Notification channel `reminders`: same ID, so the user's channel settings survive.
- Scheduled OS notifications from the old app are cancelled and rebuilt on first launch. The existing sync already cancels everything and reschedules.
- RevenueCat: same app user ID behaviour (anonymous ID or restore). Test the case of a Pro user upgrading.
- UMP consent: the Google UMP SDK stores consent in shared prefs under IAB keys, and the Flutter plugin reads the same store. Verify that a consented user isn't asked again.

---

## 5. Phased plan

Estimates assume **one experienced Flutter developer** full time. With two developers, Phases 4–5 split by feature and the total drops by about 35%.

### Phase 0: Spike and go/no-go (1.5–2 weeks)
- Create the Flutter project with the same package ID and signing setup. Install it **over** a device running the current release that has real data.
- Prove the following: drift opens `vehico.db` and reads vehicles; photos resolve; a v1 backup from the RN app decrypts (and time how long PBKDF2 takes); an Arabic RTL screen renders correctly; the widget still launches into the app through a deep link.
- Port one heavy screen (the Garage dashboard, `(tabs)/index.tsx`) and profile it against RN on a low-end Android device.
- **Exit:** a written go/no-go with measurements.

### Phase 1: Foundation (2 weeks)
- Folder layout, Riverpod, go_router skeleton with every route stubbed (from `docs/SCREENS.md`), App Lock redirect guard, deep-link parser (a port of `widget-navigation.ts` with its closed set of destinations).
- Theme token generator (`tool/gen_tokens.dart` reading `tailwind.config.js`/`global.css`), light/dark/system modes, fonts.
- i18n converter (`tool/i18n_to_arb.dart`): JSON namespaces to ARB with ICU plurals. Add a CI check that every locale has the same keys. Set up RTL with `Directionality` (no app restart needed, unlike RN's `I18nManager`).
- CI: `flutter analyze`, `dart format --set-exit-if-changed`, `flutter test --coverage`, and a release APK/AAB build. Replace `.github/workflows/ci.yml` (or add a job next to it).

### Phase 2: Data layer (3–4 weeks)
- Drift tables for all 27 tables, legacy bootstrap migration (§4.2), seeds.
- Port every `src/db/*.ts` module as a DAO plus repository: vehicles, fuelLogs, expenses, maintenance, readings, reminders, reminderLogging, routes, incomes, drivers (with the list facade and ID-collision rules), lists, checklists, insurance, safetyChecks, maintenanceSchedules, scheduleEngine, logSave/logTransaction/logValidation, taskDuplicates, activity, attention, fleet, users/app-lock, settings.
- Keep the documented invariants: monotonic odometer sync, reminder recurrence semantics, deleteDriver detach rules. Decide case by case whether to **fix or preserve** each known quirk listed in `DATA_FUNCTIONS.md` (for example, incomes not detached on driver delete). Default: preserve during migration, fix afterwards.
- Port the DB tests (migrations, vehicle scope, users authz) using drift's in-memory `NativeDatabase.memory()`.

### Phase 3: Domain logic and parity harness (2 weeks, can overlap Phase 2)
- Port `src/reports/*`, `utils/format.ts`, `date.ts`, `record-filter.ts`, `monthly-recap.ts`, `dashboard-efficiency.ts`, `activity-spend.ts`, `log-validation.ts`.
- **Parity harness:** a Node script runs the TS report functions against a set of fixture DBs and writes JSON. A Dart test runs the ported functions on the same DBs and deep-compares the results. This catches rounding, date boundary and timezone drift.
- Port the backup crypto and format, and test against the committed fixtures (§4.5).

### Phase 4: Design system and shared widgets (2 weeks)
- Port the ~45 components in `src/components`: form-field, date/time fields, segment control, list/driver/vehicle selectors, search panel, add-record sheet, multi-type modal, swipeable row, record timeline, KPI card, empty/load-error, screen header, tab bar, FAB, banners, and the 4 charts as CustomPainters.
- Accessibility: semantics labels, dynamic type (port `useDynamicType`), reduced motion, 48dp touch targets, RTL mirroring of chevrons.
- A widget catalogue screen (a replacement for `ui-stress.tsx`) and golden tests for each component in light, dark and RTL.

### Phase 5: Screens by vertical slice (5–6 weeks)
Ship each slice complete: screen, providers, validation, tests. Order goes from most-used to least:
1. Onboarding (welcome, language, vehicle, features), Garage tab, vehicle selector, vehicle form, `vehicle/[id]`
2. Fuel/charging log form (the largest at ~1.2k lines), log list, log view, history, add-record sheet
3. Expenses, incomes, routes, readings
4. Maintenance tab, maintenance form, schedules, schedule form, reminders, reminder form, drivers
5. Reports tab and report screens, PDF export
6. Checklists (templates and runs), safety checks, insurance
7. Settings, app settings, language, manage data, list editor, users and lock, backup and restore, privacy, about, Pro paywall, widget screen

Hooks such as `useLogSubmission`, `useLogValidation`, `useTaskDuplicateCheck`, `useVehicleDeletion`, `useInactiveVehicleGuard` and `useKeyboardOverlap` become providers or mixins inside their features.

### Phase 6: Platform integrations (2 weeks, partly in parallel with Phase 5)
- Notifications: permission flow, channel, immediate and scheduled reminders, refuelling notifications, tap routing. Port `test/integration/notifications`.
- Ads (banner placement and loading rules: only when focused, unlocked and not Pro) and UMP privacy options.
- RevenueCat paywall, restore, entitlement gate.
- Android widget: move the Kotlin sources from the config plugin into `android/`, keep the manifest receivers, check the deep links.
- Port the play-compliance config to Gradle directly: R8, resource shrinking, signing from `.credentials`, edge-to-edge system bars. Add ProGuard rules for the plugins.
- Biometric device-owner auth for PIN reset.
- iOS: scene lifecycle (`withIosSceneLifecycle` is referenced in `app.json` but missing from `plugins/`, so confirm what it did), permissions in Info.plist.

### Phase 7: Upgrade path QA (1.5 weeks)
- A device matrix with installed RN releases (current production and the previous one) and real-sized data. Install the Flutter build over them and check that every record, photo, setting, language, lock, Pro state, consent, notification and widget survives.
- Backup round trips RN→Flutter and Flutter→RN.
- Performance checks: cold start, Garage render, log list scrolling with 5k+ records, report generation.
- Accessibility pass (TalkBack, large fonts, Arabic).

### Phase 8: Release (2 weeks plus monitoring)
- Play internal testing, then closed testing, then a **staged production rollout** at 5%, 20%, 50% and 100%. Add crash reporting before the beta (for example Sentry or Crashlytics; there's none now).
- Bump `versionCode` above the RN build. Keep the RN branch buildable for **hotfixes until rollout reaches 100%** and is stable for 2 weeks.
- Rollback: Play can't downgrade. A "rollback" is a new RN build with a higher versionCode, so the Flutter migrations must stay **backward-compatible with the RN schema** until we're past the point of no return (additive changes only, no renames or drops).

**Total: about 21–25 weeks for one developer, or 14–17 weeks for two.** During migration, freeze new features on the RN app (bug fixes only), or the target keeps moving.

---

## 6. Web target
The RN app has web variants. Flutter web can run drift through WASM/OPFS and covers this, but it costs extra work (`.web` branches for backup storage, photos, PDFs). **Decide in Phase 0:** drop web (recommended if it isn't a real distribution channel), or put it in a post-launch phase.

---

## 7. Testing strategy

| Layer | Tooling | Source of truth |
|---|---|---|
| Domain logic | `flutter_test` (pure Dart) | Port the existing Jest unit tests one for one, plus the parity harness JSON |
| DB / migrations | drift in-memory, `drift_dev` schema tests | Migration tests run against real legacy DB snapshots |
| Backup | Fixture vectors from the TS implementation | Both directions |
| Widgets | Widget tests and goldens (light/dark/RTL) | Component catalogue |
| Flows | `integration_test` on an emulator in CI | Onboarding, add fuel log, reminder completion, backup/restore, lock/unlock |
| Upgrade | Manual and scripted (`adb install -r`) | Phase 7 matrix |

Target: domain and data coverage at least what Jest covers today. All 88 current test files should have a Dart counterpart or a written reason they were dropped.

---

## 8. Risks and mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Existing DB/photos not found after update | Data loss, the worst possible outcome | Phase 0 proof on a real device, the §4 importer, the safety backup taken automatically before the first Flutter migration |
| Schema drift between drift and the legacy DDL | Crashes or corruption | Schema dump diff in CI, legacy DB fixtures in tests |
| Backup incompatibility | Users can't restore | Fixture vectors in both directions, native crypto |
| Arabic plurals and RTL regressions | Bad UX for a core market | ICU conversion script, RTL goldens, native-speaker review |
| PDF reports look different | Reports regress | Accept a redesign, or budget extra time for `pdf` layouts |
| Widget breaks on update | Placed widgets disappear | Keep the Kotlin class names and receivers as they are |
| Ads/purchases/consent behave differently | Revenue or compliance issues | Same IDs and keys, test with RevenueCat sandbox and UMP debug geography |
| Scope creep and feature freeze fatigue | Delay | Strict parity scope, a "post-migration" backlog for improvements |
| Rollback is hard | Stuck on a broken build | Additive-only schema until stable, keep the RN build pipeline alive |

---

## 9. Definition of done
- Every route in `docs/SCREENS.md` exists, with the same behaviour and permissions.
- Every function in `docs/DATA_FUNCTIONS.md` is mapped to its Dart counterpart (tracking sheet: TS symbol → Dart symbol → test).
- The parity harness is green on every fixture DB.
- Upgrade matrix is green, and backup round trips are green in both directions.
- All 4 locales are complete. Arabic RTL has been reviewed.
- Crash-free sessions are at or above the RN baseline at 100% rollout.

---

## 10. Immediate next steps
1. Decide on web: drop it or defer it.
2. Pull a real `vehico.db`, `.schema` dump and an AsyncStorage dump from a production-like device. Commit them, anonymized, as fixtures.
3. Generate the backup test vectors and report parity JSON from the current TS code.
4. ~~Start the Phase 0 spike.~~ Started: Flutter at the repo root, legacy in `legacy-rn/`. See the tracker.
