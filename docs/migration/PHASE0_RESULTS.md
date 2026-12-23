# Phase 0 results: emulator verification (2026-12-23)

The Phase 0 exit criteria from [`../FLUTTER_MIGRATION_PLAN.md`](../FLUTTER_MIGRATION_PLAN.md), checked on an Android emulator against the **production** legacy build. Tracker rows: [`TRACKER.md`](TRACKER.md) §2 and §12.

| Criterion | Result |
|---|---|
| Flutter build installs **over** the production RN app and keeps its data | ✅ Verified |
| Database, photos and settings open in place | ✅ Verified (25/25 tables, row counts identical) |
| Legacy v1 backups decrypt | ✅ Encrypted (fixture made by legacy code) and plaintext. ⚠️ No backup made *on the device*: all backups are Pro-only, and purchases don't work on the emulator |
| Heavy screen faster than RN | ⬜ **Not verified.** Only cold start is comparable so far, and the Garage screen isn't ported. An emulator can't stand in for a low-end phone |
| Real phone with real-size data | ⬜ Still open (Phase 7 matrix) |

## Critical finding: the published package ID is `mymovo.mypp`

The **committed** `app.json` says `com.anonymous.Vehico`. The uncommitted working copy (now `legacy-rn/app.json`), every Play release in `legacy-rn/releases/` and the widget's Kotlin code all use **`mymovo.mypp`**. The Flutter app was first scaffolded with the wrong ID, and would have installed as a separate app with none of the users' data. It's fixed, and `test/core/frozen_identifiers_test.dart` now checks the Flutter ID against `legacy-rn/app.json`.

- iOS has never shipped (no `ios.bundleIdentifier`, no iOS release), so its ID isn't frozen yet. The Flutter app uses `mymovo.mypp` until the first App Store build.
- `legacy-rn/app.json` already holds hotfix **versionCode 24**. The Flutter app is at 100.

## Setup

| Item | Value |
|---|---|
| Emulator | AVD `mymovo_check`, Pixel 6, Android 17 (API 37) Play Store image, arm64, on Apple Silicon |
| Legacy build | `legacy-rn/releases/1.0.16-code23-20261111/myMovo-1.0.16-code23.aab`, the Play upload. Converted with `bundletool build-apks --mode=universal` and signed with the local debug key, so it has the same key as the Flutter debug/release builds and `install -r` is a real update |
| Flutter build | `mymovo.mypp` 2.0.0 (100), debug, then release (arm64) |

A local release rebuild of legacy-rn failed and wasn't needed. JDK 25 broke the CMake step of `react-native-screens`, and the JS bundle failed on a native `lightningcss` module. Use JDK 17 (`/opt/homebrew/opt/openjdk@17`) if a local legacy build is ever required.

## Procedure

1. Installed the legacy build and went through onboarding in **Spanish**. Added the vehicle "Hilux Flota" (Toyota Hilux 2021, ABC-1234, 120,500 km, truck, diesel) **with a photo from the gallery**, a fuel log (64.2 L, 121,350 km) and an expense (Parking $12.50). Forms were opened through the legacy `mymovo://` deep links.
2. Measured the legacy cold start, then `adb install -r` of the Flutter debug APK. Android kept `firstInstallTime` and raised the version 23 → 100.
3. Took a snapshot of the untouched legacy files with `run-as … tar` (now in `test/fixtures/legacy/device_1.0.16/`).
4. Ran `integration_test/legacy_upgrade_test.dart` on the device.
5. Restored the snapshot, installed the Flutter **release** APK over it, and measured cold start and the UI.

## What the device showed

- Legacy files sit exactly where `LegacyLocation` expects them: `files/SQLite/vehico.db` with **a 375 KB WAL holding the recent writes**, `databases/RKStorage`, `files/vehicle-photos/`, `files/backups/`.
- `user_version` was 0 (as predicted) and is now 1. `reminder_log_links`, which this install never had, was created by the schema repair.
- Row counts are identical to the snapshot in all 25 legacy tables, including rows the legacy app wrote by itself (3 reminders, 3 safety-check plans, 6 settings). `integrity_check` is `ok` and `foreign_key_check` is clean.
- The photo is stored as an absolute `file:///data/user/0/mymovo.mypp/files/vehicle-photos/…` URI and resolves to an existing file from Flutter. On Android `filesDir` doesn't move, so no rewrite is needed. iOS remains a risk (§4.4).
- AsyncStorage gave `app_language=es`, and the release build came up in Spanish. The onboarding flag is stored as **`'1'`**, not `'true'`; the onboarding port must accept both.
- Backup fixture (encrypted by the legacy code, non-ASCII password) decrypts on the device with the **native** PBKDF2 (`FlutterCryptography`) in **2.1 s** at 600k iterations.

## Cold start (`am start -W`, TotalTime, ms)

| Build | Run 1 | Run 2 | Run 3 |
|---|---|---|---|
| Legacy 1.0.16 release | 340 | 338 | 296 |
| Flutter release, first launch on legacy data | 1368 (includes legacy detection, schema repair and preference import) | 274 | 299 |

This only compares time to first frame. The Flutter screen is still a placeholder, and RN's first frame comes before its JS is ready. It is **not** the heavy-screen comparison Phase 0 asks for.

## Bugs found and fixed during this run

1. Wrong package ID (above).
2. The tab bar filled the whole screen and hid every page: the `Center` around the add button expanded inside `bottomNavigationBar`. Fixed, with a height check in `test/app/app_smoke_test.dart`.
3. `flutter test integration_test … -d <device>` **uninstalls the app when it finishes**, which deletes its data. Documented in the test header. Never run it against a phone whose data matters.

## iOS simulator (2026-12-23)

iOS has never shipped, so no real iOS upgrade exists to test. This run checks that the Flutter app builds and runs on iOS, and that its iOS legacy paths work if an iOS build of the RN app ever reaches users first.

| Item | Value |
|---|---|
| Simulator | iPhone 18 Pro Max, iOS 27.2, Xcode 27.3 |
| Build | `flutter build ios --simulator --debug` (`mymovo.mypp`), about 2 min for the first build including pods |

1. **Fresh install:** the app launched, created `Documents/SQLite/vehico.db` (WAL, `user_version` 1) and seeded it: 105 data lists, 1 user, 4 checklist templates, 6 reminder templates, 3 settings.
2. **Planted legacy data:** I placed the Android device snapshot where expo-sqlite and AsyncStorage keep data on iOS: `Documents/SQLite/vehico.db`, `Documents/vehicle-photos/`, and `Library/Application Support/mymovo.mypp/RCTAsyncLocalStorage_V1/manifest.json` with `app_language=ar`. The photo URI was rewritten to an **old container UUID** to mimic a reinstall or a restore to a new phone.
3. `integration_test/legacy_upgrade_test.dart` passed 5/5:
   - DB opened in place, `user_version` 0 → 1, row counts intact, `integrity_check` ok;
   - stale photo URI: `storedPathExists=false` and `resolved` to the current container, so the file exists;
   - language `ar` and onboarding imported;
   - backup fixture decrypts natively in 2.8 s.
4. Replanted the data (the test uninstalls the app) and ran the app with `flutter run`. It came up **in Arabic, mirrored right to left**, and the data and prefs (`migration.legacy_kv_imported=true`) were intact.

The iOS container-path problem (§4.4) is handled by `lib/data/legacy/legacy_files.dart`, tested in `test/data/legacy_files_test.dart`. It tries the stored path first, then rebuilds the path from the `vehicle-photos`/`attachments` folder under the current document root. Screens that show photos must use it.

Gotcha: `flutter test integration_test -d <ios-sim>` writes the **test harness** into `build/ios/iphonesimulator/Runner.app`. Installing that bundle afterwards gives a white screen, because it waits for a test driver. Rebuild with `flutter build ios --simulator` or use `flutter run` before installing by hand.

## Still open

- On-device backup made by the legacy app (needs a Pro test account, or a hotfix that allows backup in debug).
- Heavy-screen comparison: port the Garage dashboard, then measure on a real low-end Android phone.
- Real phone, real-size data, and the previous release (1.0.15, code 22) as a second starting point.
- iOS: never shipped, so the decision is whether iOS starts as a new app. The legacy-path code is verified on the simulator anyway (above).
- Attachments: `LegacyFiles.resolve` covers them, but no attachment was created in either run.
