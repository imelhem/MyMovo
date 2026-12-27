# MyMovo Flutter migration tracker

The single source of truth for migration progress. The plan and its reasoning are in [`../FLUTTER_MIGRATION_PLAN.md`](../FLUTTER_MIGRATION_PLAN.md).

**Legend:** ⬜ not started · 🟨 in progress · ✅ done · ➖ dropped (reason in Notes)

**How to update**
- Change a row's status in the same PR that does the work, and put the PR number in Notes.
- When a screen lands, also set its `status:` in `lib/app/routes.dart` and register its builder in `migratedScreens` (`lib/app/router.dart`).
- A row is ✅ only when its Dart counterpart exists **and** is tested (domain and data rows) or has a widget/golden test (UI rows).
- Rows in sections 3–9 were generated from the legacy tree on 2026-12-23. Add a row by hand for any legacy file added after that.

## 1. Status summary

| Phase | Scope | Status |
|---|---|---|
| 0 | Spike and go/no-go: open real DB in place, decrypt v1 backup, RTL, heavy-screen perf | 🟨 Emulator-verified against the production build: in-place update, DB/photos/settings, backup decrypt ([PHASE0_RESULTS.md](PHASE0_RESULTS.md)). Open: heavy-screen perf, real phone |
| 1 | Foundation: project, theme, i18n, router, CI | ✅ Done. See §2 |
| 2 | Data layer | ✅ Logs, reminders, reminder logging, checklists, drivers, activity, schedules, safety checks, attention, insurance, fleet, lists, users, the App Lock PIN reset, `startup.ts` and the legacy boot backfills done |
| 3 | Domain logic and parity harness | ✅ All 26 modules done, reports maths included (§7) |
| 4 | Design system and shared widgets | ✅ All 53 components done |
| 5 | Screens (slices 5.1–5.7) | ✅ All 53 routes migrated |
| 6 | Platform integrations | ✅ Notifications, backup, purchases, ads (consent and banners), Android widgets, release signing and R8 (§9, §11). Play-signed build waits on the signing credentials |
| 7 | Upgrade-path QA | 🟨 Emulator: install over the production RN build, data, photos, backup (§2, §12); pre-migration snapshot of `vehico.db`. Open: real phone, Pro and UMP consent across the update, widgets placed under RN, upgrade matrix (§12) |
| 8 | Release | ⬜ Needs the decisions in §13 and the crash reporting choice (§2) |

## 2. Foundation (Phases 0–1)

| Status | Item | Where | Notes |
|---|---|---|---|
| ✅ | RN app moved to `legacy-rn/`, still runs its own Jest suite | `legacy-rn/` | Read-only reference; hotfixes only |
| ✅ | Flutter project at repo root (Flutter 3.50.1, Dart 3.14, `material_ui`) | `pubspec.yaml` | Stack mirrors Milleem (`~/Projects/TallyZero`) |
| ✅ | Frozen identifiers: Android `mymovo.mypp` (the published ID; the committed app.json's `com.anonymous.Vehico` is stale), scheme `mymovo`, version code above legacy `app.json` (24). iOS never shipped, so not frozen | `android/`, `ios/`, `test/core/frozen_identifiers_test.dart` | |
| ✅ | Legacy schema exported from the real legacy boot | `test/fixtures/legacy/`, `legacy-rn/test/migration-export/` | 25 tables + lazily created `reminder_log_links` |
| ✅ | Drift schema identical to the legacy schema | `lib/data/db/schema.drift`, `test/data/legacy_schema_parity_test.dart` | Checks columns, FKs and indexes |
| ✅ | Open `vehico.db` in place at the legacy path (Android `filesDir/SQLite`, iOS `Documents/SQLite`) | `lib/data/db/legacy_location.dart`, `open_database.dart` | WAL, busy_timeout, foreign_keys as legacy |
| ✅ | Legacy DB detection (no `user_version`), schema repair, `user_version` 1 | `lib/data/db/database.dart`, `schema_repair.dart` | |
| ✅ | Fresh-install seeds identical to legacy | `assets/seed/legacy_seed.json` | Lists, Owner, checklist + reminder templates |
| ✅ | AsyncStorage import (`app_language`, `vehico_onboarding_completed`) | `lib/data/legacy/legacy_kv_store.dart`, `lib/app/bootstrap.dart` | Android RKStorage, iOS manifest.json |
| ✅ | i18n: 1,721 keys × 4 locales converted to ARB with ICU plurals | `tool/i18n_to_arb.dart`, `lib/l10n/`, `tool/i18n_key_map.json` | 103 legacy translation gaps in `tool/i18n_report.md` |
| ✅ | Theme tokens (palette, chart, status colours), bundled Fira + IBM Plex Sans Arabic + Ionicons (from @expo/vector-icons 15.1.1) | `lib/app/theme.dart`, `assets/fonts/`, `lib/app/ionicons.dart` (`tool/gen_ionicons.py`) | NativeWind's native rem is 14px: `lib/shared/widgets/tw.dart` (`TwSize`, `sp()`, radii) scales every rem class by 0.875; `[Npx]` classes and RN style numbers stay pixels |
| ✅ | Router: all 53 legacy routes registered, tab shell, modal presentation | `lib/app/routes.dart`, `router.dart`, `shell.dart` | Placeholders until migrated Fix (2026-12-26): a screen opened straight from a link is alone on the stack; Close (`popOrHome`, used by all 37 former `context.pop()` calls) and Back go to the Garage instead of throwing "nothing to pop" or leaving the app. |
| ✅ | Startup error screen instead of crash loop | `lib/app/app.dart` | |
| ✅ | CI: Flutter analyze/test + generated-code check; legacy Jest job kept | `.github/workflows/ci.yml` | |
| ✅ | App Lock and onboarding redirects (legacy `AppGate`) | `lib/app/router.dart`, `lib/app/onboarding.dart` | `lockRedirect` first (every location but `/lock` goes to `/lock`, with a validated `widgetReturnTo` from `/widget`), then `onboardingRedirect` (not completed and no vehicles at startup sends everything outside `/onboarding/` to the welcome). The vehicle count is read once at boot, as legacy's gate. Redirects run before any page builds, so a gated screen never mounts |
| ✅ | Settings provider (theme preference, units, formats) from `app_settings` | `lib/app/providers.dart` (`settingsProvider`), `lib/data/settings/app_settings.dart` | Loaded before the first frame, as legacy. Tests: `test/data/app_settings_test.dart`, `test/app/language_test.dart` |
| ✅ | Language fallback to legacy SQLite `language` setting | `lib/app/language.dart`, `lib/app/bootstrap.dart` (`prepareSession`) | Saved → SQLite row → device → en; the row stays a mirror. **Deliberate change:** legacy treated a *missing* row as 'en' and overrode the device locale on fresh installs; now only a stored row counts |
| ✅ | Colour themes (Pro) | `lib/app/theme.dart` (`AppColorTheme`, palettes), `lib/app/providers.dart` (`colorThemeProvider`, `effectiveColorThemeProvider`), `lib/features/settings/color_theme_picker.dart`, Pro and App settings screens | Flutter-only feature (owner request, 2026-12-26). Six themes: Classic (the shipped palette, default) and the brand identity's "Colour options" page: Teal, Road-sign blue, Asphalt, Racing green, Plum. Light colours come from each option's key board; dark variants and text shades are derived and tested to 4.5:1. The choice lives in preferences (`ui.color_theme`), not in `app_settings`, so legacy builds and backups never see it. Without Pro (where purchases are supported) the app paints Classic and keeps the choice. On iOS a tap on a theme also switches the home screen icon (alternate icons `AppIcon-<Theme>`, rendered by `tool/render_brand_icons_test.dart`, switched over the `mymovo/app_icon` channel in `AppDelegate.swift`); Teal is the main icon. Android (owner approved, 2026-12-26): the launcher entry is one of six `activity-alias`es (`.IconTeal` enabled by default, `AppColorTheme.androidAlias`) instead of `MainActivity` itself; `MainActivity.kt` enables the chosen alias when the app goes to the background, because Android ends the task of a disabled launcher entry. Updating from the RN app moves the launcher entry, so a launcher may drop a pinned home screen icon once (Pixel kept it). Icons come from `tool/render_brand_icons_test.dart`. Development: `flutter run` starts the first alias (`.IconTeal`) and fails once another theme's icon is active; pick Teal in the app, or start the enabled alias with `adb shell am start -n mymovo.mypp/.Icon<Theme>` and use `flutter attach` |
| ✅ | App icons, splash and launch intro (`flutter_launcher_icons`, `flutter_native_splash`) | `flutter_launcher_icons.yaml`, `flutter_native_splash.yaml`, `assets/launcher/`, `lib/shared/widgets/{brand_art,brand_mark,launch_intro}.dart`, `tool/render_brand_icons_test.dart` | Deliberate change (owner request, 2026-12-25; mark updated 2026-12-26): the brand identity's two-drum mark (a white "M" drum and the signal "o" drum, from the "App icon master" board) replaces the legacy icon. Below 48 px, `BrandMarkTile` draws the rolling drum alone, as the Logo board asks. The PNGs are rendered from its geometry by `flutter test tool/render_brand_icons_test.dart`, then `dart run flutter_launcher_icons`. Adaptive background is `#127774`, with an Android 13 themed (monochrome) icon. The splash is teal with the mark. Each cold start plays `LaunchIntro`: the "o" drum rolls up two digits and the Play Store car drives in, about 1.7 s. A tap skips it; reduced motion and tests turn it off. Headers use `BrandMarkTile` |
| 🟨 | Install over production RN build with real data | `integration_test/legacy_upgrade_test.dart`, `test/fixtures/legacy/device_1.0.16/` | ✅ Emulator, production 1.0.16 AAB (see PHASE0_RESULTS.md). ⬜ Real phone |
| ✅ | Backup v1 decrypt spike with fixtures generated from TS | Superseded by the full port (`lib/data/backup/`); fixtures in `test/fixtures/backup/`, test `test/data/backup/legacy_files_test.dart` | Host and device (native PBKDF2 2.1 s). On-device legacy backup not made: backups are Pro-only |
| ⬜ | Garage dashboard perf spike vs RN on a low-end Android device | | **Phase 0 exit criterion.** Only cold start compared so far (~300 ms both, placeholder screen) |
| ⬜ | Decision: web target dropped or deferred | plan §6 | |
| ⬜ | Crash reporting chosen and wired (Sentry or Crashlytics) | | Before beta |


## 3. Screens

Generated from `lib/app/routes.dart`; `test/app/route_registry_test.dart` fails if a legacy screen is missing. Slices are the order in plan §5 Phase 5.

| Status | Route | Legacy screen (`legacy-rn/src/app/…`) | Presentation | Slice | Notes |
|---|---|---|---|---|---|
| ✅ | `/` | `(tabs)/index.tsx` | tab | 5.1 | `lib/features/garage/garage_screen.dart`, `test/features/garage/garage_screen_test.dart`. Attention counts, this month (spend, efficiency, trends), checklist card, recent activity with recaps, delete, checklist toggle, reload on focus. Search (header button, SearchPanel over every record, results count, no-matches art) and the `can('edit')` gate on the checklist toggle done. Notification refresh after each load done. Dashboard and in-feed banners done. ViewAll `hitSlop` not reproduced (touch target is the text) Deliberate change (App UI design, 2026-12-26): the vehicle picker is a hero odometer card (`VehicleDropdown(hero: true)`), one `ReminderStatusLine` replaces the three counters, and the month's spend sits on an accent-filled tile. Board pass (2026-12-26, owner: keep checklists and the full feed, take the styling): hero adds "{distance} this month"; reminder link "View"; tiles "Spent in {month}" / "{n} records" and "Fuel use", no "This month" head (Reports is a tab); borderless cards, 20pt bold section heads; activity rows are an icon tile, "Type · title", date · odometer, amount. |
| ✅ | `/reports` | `(tabs)/reports.tsx` | tab | 5.5 | `lib/features/reports/reports_screen.dart`, `test/features/reports/reports_screen_test.dart`. `tab`/`vehicle` live in the URL (`context.go`, as `router.setParams`); donut filters by `category`/`fuelType`/`serviceType`. Deliberate: `reports.slices.*` labels are translated for display (legacy showed raw keys), and the empty state drops `reports.empty.hint`, which no locale defines. PDF share: `features/reports/pdf_document.dart` ports the HTML template verbatim (test `pdf_document_test.dart`); `shared/share_report_pdf.dart` prints it with `printing`'s `convertHtml` (platform WebView, as expo-print) and shares through `DeviceMedia`. Exported donut labels are translated like the screen's. Verified on the Android emulator: share sheet with `myMovo-expense-all-<date>.pdf`, A4 PDF with metrics and charts Restyle (App UI design, 2026-12-26): the data tabs open on their lead sum of money in large type, then the other figures as a two-column grid of cards; figures with no value are hidden (deliberate: legacy's sideways carousel kept them off screen, a grid would be a wall of dashes). The biggest month of a monthly bar chart is on the brand yellow, a paired series is yellow, each figure sits over its own bar; flat 20-radius chart cards. Board pass (2026-12-26): share in the title row; the dates as a pill beside the vehicle pill (entry count read to screen readers); tabs are 40pt pills with no rule (the indicator still tracks, drawn invisibly); summary and KPI cards borderless with plain sentence-case titles, no icon tiles. |
| ✅ | `/maintenance/reminders` | `(tabs)/maintenance/reminders.tsx` | tab | 5.4 | `lib/features/reminders/reminders_screen.dart`, `test/features/reminders/reminders_screen_test.dart`. Workspace for one vehicle or all, stats, filters, licence rows, suggestions, detail view with edit / delete / log, `?vehicleId=` and `?reminderId=`. Notification refresh after each load done; `useResetStackOnEntry` covered by the tab `go`; `can()` gates as legacy (Add and suggestions on create; Edit, Delete and Log on edit, delete and create). Scope changes stay in screen state instead of `router.setParams`. Failure alert uses Material's localized OK (RN's was always "OK") Deliberate change (App UI design, 2026-12-26): one `ReminderStatusLine` replaces the four stat tiles (the "completed this month" and vehicle counts are gone), and the filter is a segmented control. Board pass (2026-12-26): vehicle pill with the status beside it (no status card), header "+ Add", "Suggested" as a 20pt head, borderless suggestion rows without icons, borderless reminder cards. |
| ✅ | `/settings` | `(tabs)/settings.tsx` | tab | 5.7 | `lib/features/settings/settings_screen.dart`, `test/features/settings/settings_screen_test.dart`. Every section and row with `can()` gating, the Pro row when purchases are supported, the user and role row, language name, and Share app (`DeviceMedia.shareText`, with the failure notice). Ad privacy row done. On a successful share, legacy's web-only "link copied" notice does not apply Deliberate change (App UI design, 2026-12-26): the "Settings" row reads "Formats and units", and Pro is a filled card after Data instead of the first section. Board pass (2026-12-26): sentence-case section names, borderless cards with hairlines, rows without icons or description lines (descriptions are screen-reader hints; a share failure still shows as a note), the current value at the row end. |
| ✅ | `/maintenance` | `(tabs)/maintenance/index.tsx` | push | 5.4 | `lib/features/maintenance/maintenance_screen.dart`, `test/features/maintenance/maintenance_screen_test.dart`. Vehicle header, service cards, swipe to delete, drivers button, FAB, load error and retry. `useResetStackOnEntry` is not needed: go_router keeps one stack Restyle (App UI design, 2026-12-26): "{amount} in 12 months" above the list; cards show the service and its cost, then date · odometer, then the note and the kind chip; "+ Add" in the header. |
| ✅ | `/maintenance/drivers` | `(tabs)/maintenance/drivers.tsx` | push | 5.4 | `lib/features/maintenance/drivers_screen.dart`, `test/features/maintenance/drivers_screen_test.dart`. This month's driver rollup, rows with inactive and licence badges, a sliding detail view (edit and delete gated by `can()`), the add/edit sheet with validation, and swipe to delete with the linked-records warning Restyle (App UI design, 2026-12-26): drivers are rows of one card (solid initial avatar, records at the end, the licence as a coloured dot and line), "This month" follows with each driver's net; "+ Add" in the header replaces the bottom button. |
| ✅ | `/logs` | `(tabs)/logs/index.tsx` | push | 5.2 | `lib/features/logs/log_list_screen.dart` (`LogListScreen`, fuel segment). Swipe deletes with no confirmation, as legacy. The segment switch is `pushReplacement`. Restyle (App UI design, 2026-12-26): records are rows of one card split by hairlines (no icon circle): when and the amount, then the facts (amount, price, odometer, station, fuel, full tank) or the note; the fuel list opens with the latest fuel use on the hero fill. |
| ✅ | `/logs/expenses` | `(tabs)/logs/expenses.tsx` | push | 5.2 | Same `LogListScreen`, expenses segment. |
| ✅ | `/vehicle/:id` | `vehicle/[id].tsx` | push | 5.1 | `lib/features/vehicles/vehicle_details_screen.dart`, `test/features/vehicles/vehicle_details_screen_test.dart`. Deliberate change: a new photo is copied before the old one is removed (legacy removed first, losing it if the copy failed) Board pass (2026-12-27): full-width hero (the photo, uncropped, or the brand car on hills) with back and camera buttons; name, make/model/year and a small plate; the odometer on drums (the value is the screen-reader label); details in one card with hairlines (Make/Model/Year rows kept) and an Active note; Edit (plus Log hours for hour meters) and a full-width Delete vehicle. Replaces `VehicleIdentityBoard`. |
| ✅ | `/vehicle-form` | `vehicle-form.tsx` | modal | 5.1 | `lib/features/vehicles/vehicle_form_screen.dart`. The free-tier vehicle limit reads the RevenueCat `purchasesProvider` (Android only, as legacy). The limit itself is not yet checked on a Play-enabled device. Board pass (2026-12-27): 26pt title with a close button (Cancel moves there; one full-width Save); photo as a brand band (the photo, uncropped, or the brand car) whose Photo button offers Library / Camera / Remove; name, make+model, year+plate in one field group; borderless type and fuel pills; the unit as card segments; AdBlue as a switch row (the question stays its screen-reader label). The shared photo, unit and fuel parts restyle the onboarding vehicle step too. |
| ✅ | `/history` | `history.tsx` | push | 5.2 | `lib/features/logs/history_screen.dart`. The no-matches art (`SearchNoMatchesArt`, shared with the Garage) tints its tile with the brand colour, as legacy's `bg-amber/10` class |
| ✅ | `/garage` | `garage.tsx` | push | 5.1 | `lib/features/vehicles/garage_list_screen.dart` (the home tab is `garage_screen.dart`), `test/features/vehicles/garage_list_screen_test.dart` Board pass (2026-12-27): header Add (replaces the bottom Add car; the empty state keeps its button); month net on a brand hero with Report (the two gauge cards go; open reminders now show as each vehicle's status chip); vehicle cards with a coloured band, the Play Store car and a status chip, then name/driver/net and Income/Spend/Per km; View/Select/Edit/Delete kept as a light action row. |
| ✅ | `/cars` | `cars.tsx` | push | 5.1 | `lib/features/vehicles/cars_screen.dart` Board pass (2026-12-27): back button and 28pt title, a "Tap a car to edit it" line, one card with hairline rows (a wide photo tile, or the brand car on a brand/amber/ink tile), square delete buttons, then Add car and a note on what deleting removes. |
| ✅ | `/fleet` | `fleet.tsx` | push | 5.5 | `lib/features/fleet/fleet_screen.dart`, `test/features/fleet/fleet_screen_test.dart`. Deliberate change: the cost caption gets the vehicle's unit (`Cost / km`); legacy passed none and showed a literal `{{unit}}` Board pass (2026-12-27): back button, 28pt title, Report on a card; borderless stat cards; a "Who earned, who spent" card with income (brand) and spend (ink) bars per vehicle (the amounts are the bars' screen-reader label); per-vehicle rows in one card (cost per unit on the right, reminders and last service as a third line); drivers in one card under "Drivers", with income and spend on the right. |
| ✅ | `/app-settings` | `app-settings.tsx` | push | 5.7 | `lib/features/settings/app_settings_screen.dart`, `test/features/settings/app_settings_screen_test.dart` (legacy had no test). Theme, language link, date / currency / fill / efficiency sheets, custom currency with validation, decimals, odometer note, reminder advance and time (saved only when valid), example line. Sheets use `showModalBottomSheet` (its own slide) instead of legacy's 220 ms translate; keyboard avoidance is the sheet's `viewInsets` padding |
| ✅ | `/manage-data` | `manage-data.tsx` | push | 5.7 | `lib/features/settings/manage_data_screen.dart`, `test/features/settings/lists_screens_test.dart`. Counts reload on focus. Charging networks and income sources have no translation in any locale, so they show legacy's English fallback (`listCategoryRowLabel`) Board pass (2026-12-27): no caps "Lists" label; one borderless card with hairline rows; the saved count is a trailing number ("N saved" kept as the screen reader hint). |
| ✅ | `/about` | `about.tsx` | push | 5.7 | `lib/features/settings/about_screen.dart`, `test/features/settings/about_privacy_screen_test.dart`. App card, four highlights, policy link, footer; all text through `BrandText` as legacy Board pass (2026-12-27): borderless cards, larger icon, slogan in brand colour, plain version line, "Your privacy" as a heading; the full privacy and AdMob text stays. |
| ✅ | `/privacy` | `privacy.tsx` | push | 5.7 | `lib/features/settings/privacy_screen.dart`, same test. Intro, the 14 sections in legacy order, effective date, footer outside the scroll. `AdPrivacyOptions` after the intro, as legacy Board pass (2026-12-27): Summary as a brand hero; the other 13 sections as an index card whose rows open their full text in place. |
| ✅ | `/backup` | `backup.tsx` | push | 5.7 | `lib/features/settings/backup_screen.dart`, `test/features/settings/backup_screen_test.dart`. Export (plain / encrypted), import by picker or from the saved list, mode choice plus two confirmations, share, delete with confirm, Pro gate before export and restore. The folder is legacy's `<filesDir>/backups`, so legacy-made backups are listed. Dates use the app locale (`DateFormat.yMd().add_jms()`) where legacy used the device's `toLocaleString`. Checked on the emulator: layout, Pro gate, a saved row, delete (export/restore are Pro-gated there, as no billing) Board pass (2026-12-27): section headings; plain/encrypted as `CardSegments` with the password (or plain note) in one card; full-width Create; restore password and a "Choose a file" row in one card; saved backups as rows with icon actions in one card; header subtitle dropped. |
| ✅ | `/pro` | `pro.tsx` | push | 5.7 | `lib/features/settings/pro_screen.dart`, links through `url_launcher`. A real purchase still needs a Play-enabled device (emulator has no billing). Board pass (2026-12-27): the offer on a brand hero with a feature checklist; plan cards borderless with the price at the end (tap still buys, as legacy); links centred; theme picker borderless. The full-page paywall of the board was not taken, since the page also holds the theme picker. |
| ✅ | `/list-editor` | `list-editor.tsx` | push | 5.7 | `lib/features/settings/list_editor_screen.dart`, same test. Fixed fuel types, add / rename dialog (`InlineModal`), swipe to delete with confirm, usage counts, expense categories open `/reports?tab=expense&category=`. Title falls back to "List" for the two untranslated categories, as legacy. Checked on the emulator Board pass (2026-12-27): rows joined into one card with hairlines (each stays swipeable); square icon tiles; a chevron in place of the pencil. |
| ✅ | `/users` | `users.tsx` | push | 5.7 | `lib/features/settings/users_screen.dart`. Legacy hides the dialog's name, role and active fields (`display: none`), so only the PIN field is ported; the save still carries them through. Turning the lock on ends the session at once, as legacy. Checked on the Android emulator (dialogs opened and cancelled). Board pass (2026-12-27): borderless cards; lock row with an icon tile; "Who can use the app" as a heading (was the header subtitle); owner as an initial avatar; outlined Set PIN button. |
| ✅ | `/incomes` | `incomes.tsx` | push | 5.3 | `lib/features/logs/incomes_screen.dart`. A vehicle switch shows the spinner, as legacy. |
| ✅ | `/lock` | `lock.tsx` | push | 5.7 | `lib/features/settings/lock_screen.dart`. Unlock uses `context.go` (legacy `router.replace`). A stored role legacy doesn't know shows no label (legacy showed the raw i18n key). |
| ✅ | `/language` | `language.tsx` | push | 5.7 | `lib/features/settings/language_screen.dart`, `test/features/settings/language_screen_test.dart`. Verified on the emulator, including the switch to Arabic (right to left) Board pass (2026-12-27): note first; `LanguageSelector` is a card per language with a radio, the chosen one outlined (also on onboarding); RTL badge folded into the Arabic subtitle. |
| ✅ | `/widget` | `widget.tsx` | push | 5.7 | `lib/features/vehicles/widget_entry_screen.dart`. Legacy `router.replace` left the tabs underneath, so this goes to `/` and pushes the destination (Back and a form's save return to the Garage); the Reminders tab is switched to instead. The read-only alert shows over the destination. Checked on the emulator with deep links (fuel form, Back, unknown car). |
| ✅ | `/log` | `log.tsx` | push | 5.2 | `lib/features/logs/log_screen.dart`, `test/features/logs/log_screen_test.dart`. Nothing in legacy links here; kept for deep links. Saves straight to the repositories, as legacy did (no log-validation dialog or reminder link) Board pass (2026-12-27): square back button, 28pt title; Fuel/Expense as card segments (the shared `SegmentControl`, so the log lists too); fuel: date/time, odometer, amount+price, station and Full tank in one field group, then Total cost as the accent field (the separate total card now shows for expenses only, on the amber fill); expense: description, amount+discount, odometer in one group; borderless pills. |
| ✅ | `/log-view` | `log-view.tsx` | push | 5.2 | `lib/features/logs/log_view_screen.dart`: covers every record kind, checklist ticking, attachments and edit. Reloads when a deep link changes `kind`/`id`. Feather font bundled (`lib/app/feather_icons.dart`, `tool/gen_feather_icons.py`). Deliberate change: legacy named IBM Plex fonts it never loaded, so the screen fell back to the system font; here it uses the app's Fira sans and mono at the same sizes Restyle (App UI design, 2026-12-26): hero on the theme hero fill with white figures and chips, flat 20-radius cards, sentence-case section titles, the total on the amber fill; income, reading, route and reminder details get the same hero. |
| ✅ | `/checklists` | `checklists.tsx` | push | 5.6 | `lib/features/checklists/checklists_screen.dart`. Spinner only before the first load, as legacy; one shared new-item draft. Checked on the Android emulator. |
| ✅ | `/checklist-run` | `checklist-run.tsx` | push | 5.6 | `lib/features/checklists/checklist_run_screen.dart`. Legacy keeps `chevron-back` in RTL here; kept. Board pass (2026-12-27): square back button, 26pt title; progress on the brand fill with "N to go" / All done and one segment per item (a plain bar past 12); items in one card with hairlines and square checkboxes (no strike-through); notes in a captioned card; a "Saved as you tick" note. Checked with a test-rendered screenshot (the emulator has no runs). |
| ✅ | `/insurance` | `insurance.tsx` | push | 5.6 | `lib/features/insurance/insurance_screen.dart`. Long-press menu and confirmations use `showAlertButtons` (`lib/shared/alert.dart`). Checked on the Android emulator: add, list, swipe delete. |
| ✅ | `/maintenance-schedules` | `maintenance-schedules.tsx` | push | 5.4 | `lib/features/reminders/maintenance_schedules_redirect.dart`: goes to `/maintenance/reminders`, keeping `vehicleId`. |
| ✅ | `/ui-stress` | `ui-stress.tsx` | push | 5.7 | `lib/features/dev/ui_stress_screen.dart`: the same eleven ReminderCard fixtures; release builds go home (legacy `__DEV__`). Adds a safe area (legacy ran under the status bar). Checked on the emulator |
| ✅ | `/fuel-log-form` | `fuel-log-form.tsx` | modal | 5.2 | `lib/features/logs/fuel_log_form_screen.dart`. Fill-up trio, charging trio, session timer, plug-in hybrid modes. Checked on the Android emulator. Board pass (2026-12-26): odometer first, then one card of date, time, amount and price (a charge keeps its date row), station and full tank share a card. Charge board pass (2026-12-26): session timer as a dark hero card (amber Start/Stop, white Reset); charging location as `CardSegments` (tap again to clear); kWh/kW and minutes/cost-per-kWh in one card; borderless auto hint; the charging cost is the amber total with the efficiency preview under it; station, network and battery in one card. Not seen on the emulator (needs an EV vehicle; switching would save the last vehicle). |
| ✅ | `/expense-form` | `expense-form.tsx` | modal | 5.3 | `lib/features/logs/expense_form_screen.dart`, covering create, edit, logging from a reminder, validation and the zero-total check. Content sits in a SafeArea (legacy iOS page sheets inset it). Text inputs are read with JS `Number`/`parseFloat` semantics (`lib/core/js_number.dart`). A non-numeric `?id=` opens a new form (legacy kept `NaN`). Checked on the Android emulator. Board pass (2026-12-26): title joins the date/time/odometer card; "What was it for?" over type chips (list types, Other, extras and the chosen; a shown chip stays when unticked), "+ New type" opens the picker; each type's cost and the discount share one card. |
| ✅ | `/maintenance-form` | `maintenance-form.tsx` | modal | 5.4 | `lib/features/logs/maintenance_form_screen.dart`, with the same shared parts as the expense form. Adds the kind pills, removable type chips, kept parts and labour costs, and reminders from schedules (the `[schedule:N]` tag is stripped) or safety checks (adds `SafetyCheckRepository.backsReminder`). Checked on the Android emulator. Board pass (2026-12-26): kind as a segmented control; "Work done" over service-type chips (shared `type_cost_fields.dart` with the expense form), "+ New type" opens the picker; each type's cost (remove button per row) and the discount share one card. |
| ✅ | `/reminder-form` | `reminder-form.tsx` | modal | 5.4 | `lib/features/reminders/reminder_form_screen.dart`, with kind, due mode, recurrence and templates, and the duplicate check on create. Legacy quirks kept: the template summary's missing `reminderForm.dueDate` key shows humanized "Due Date", the template button reuses the reports "change vehicle" label, and seeded templates with repeat count 0 fill "0", which fails validation until cleared. Checked on the Android emulator. Board pass (2026-12-26): segmented controls with the chosen option as a card; the kind switch has no visible label (kept for screen readers); muted section labels; the repeat fields share one card; borderless hint. |
| ✅ | `/route-form` | `route-form.tsx` | modal | 5.3 | `lib/features/logs/route_form_screen.dart`. Trip and freight modes, validation through `LogValidator`. Checked on the Android emulator. Board pass (2026-12-26): shared `CardSegments` (also used by the reminder and service forms); a rail with start and end dots joins the two cards; distance on a brand card; rate and total share one card. Freight side too: cargo/contractor/unit, amount/weight/volume and value/installments as three cards; driver, income/reimbursement, reason and note in one card. |
| ✅ | `/reading-form` | `reading-form.tsx` | modal | 5.3 | `lib/features/logs/reading_form_screen.dart`, the first form on the shared `lib/shared/log_form/form_chrome.dart` frame. Meter labels are in `lib/shared/meter_labels.dart`. Board pass (2026-12-26): "What does the odometer say?" over centred drums; −/+ steppers with "N km more than last time" (the legacy hint shows when not past the last). |
| ✅ | `/income-form` | `income-form.tsx` | modal | 5.3 | `lib/features/logs/income_form_screen.dart`. The trip picker is a `showGeneralDialog`; tapping the selected trip clears it, as legacy. Checked on the Android emulator. Board pass (2026-12-26): amount as a large hero card; source as single-choice chips (Other last; "+ New type" opens the list picker via `ListSelectField.trigger`); description, date/time and trip in one card; driver, odometer, payment and notes in another. |
| ✅ | `/checklist-form` | `checklist-form.tsx` | modal | 5.6 | `lib/features/checklists/checklist_form_screen.dart`. Only creates runs (legacy has no edit mode here). An unknown `templateId` falls back to the first template. |
| ✅ | `/insurance-form` | `insurance-form.tsx` | modal | 5.6 | `lib/features/insurance/insurance_form_screen.dart`; type and status labels in `insurance_labels.dart`. Shared `ChoicePill`/`LabeledGroup`/`AddVehicleButton` added to `form_chrome.dart`. Board pass (2026-12-26): no vehicle caption; start and end dates side by side over the open-ended note; status as `CardSegments`; shared `ChoicePill` is now a borderless 44px chip and `LabeledGroup` captions are small and muted (every form). |
| ✅ | `/safety-checks` | `safety-checks.tsx` | modal | 5.6 | `lib/features/reminders/safety_checks_screen.dart`. Checked on the Android emulator. Board pass (2026-12-27): 26pt title, no repeated panel title; each card is icon + name + schedule with the adjust button in one row, a thicker bar, then status and Checked (filled when due, outlined otherwise); plain text instead of mono; guidance in a tinted note. |
| ✅ | `/maintenance-schedule-form` | `maintenance-schedule-form.tsx` | modal | 5.4 | `lib/features/reminders/schedule_form_screen.dart`. A template link converts the distance to miles; a template pill keeps km (legacy). An invalid interval counts as missing for the no-trigger rule, as JS `== null` does. Has the duplicate check, reminder sync on save, and Log service through the attention route. Checked on the Android emulator. Board pass (2026-12-27): vehicle first (its label kept for screen readers); template pills borderless under a heading; service+category, the two intervals (under "Whichever comes first") and last date/distance/notes in field groups; new: a live "Next due" preview on the brand fill, from the same `computeNextDue` the save uses. |
| ✅ | `/onboarding/welcome` | `onboarding/welcome.tsx` | push | 5.1 | `lib/features/onboarding/welcome_screen.dart`, `test/features/onboarding/onboarding_test.dart`. First-run and returning variants, staggered entrance. Checked on the emulator Board pass (2026-12-27): brand hero (icon, wordmark, slogan, the car on hills), left-aligned title and intro, the privacy and no-upload pillars as rows of one card, then the button; the entrance reveal is kept. |
| ✅ | `/onboarding/language` | `onboarding/language.tsx` | push | 5.1 | `lib/features/onboarding/language_screen.dart`, same test. Checked on the emulator Board pass (2026-12-27): 28pt title, left-aligned 17pt intro; the shared onboarding back button is a rounded square on the card fill and the skip link is brand semibold. |
| ✅ | `/onboarding/vehicle` | `onboarding/vehicle.tsx` | push | 5.1 | `lib/features/onboarding/vehicle_screen.dart`, same test. As legacy, saves only the first driver (no `vehicle_drivers` rows, no safety-check sync), unlike the vehicle form. Photo, unit, type and plug-in pieces now shared with the vehicle form (`lib/shared/widgets/vehicle_form_parts.dart`). Checked on the emulator Board pass (2026-12-27): left-aligned 28pt title; the shared photo band; name, make+model, year+plate in one field group; unit, type and fuel before the odometer; Back and Create kept, the skip link moved under them. |
| ✅ | `/onboarding/features/fuel` | `onboarding/features/fuel.tsx` | push | 5.1 | `OnboardingFeatureStepScreen` + `onboardingSteps` in `lib/shared/widgets/onboarding.dart`; same test |
| ✅ | `/onboarding/features/expenses` | `onboarding/features/expenses.tsx` | push | 5.1 | `OnboardingFeatureStepScreen` + `onboardingSteps` in `lib/shared/widgets/onboarding.dart`; same test |
| ✅ | `/onboarding/features/maintenance` | `onboarding/features/maintenance.tsx` | push | 5.1 | `OnboardingFeatureStepScreen` + `onboardingSteps` in `lib/shared/widgets/onboarding.dart`; same test |
| ✅ | `/onboarding/features/checklists` | `onboarding/features/checklists.tsx` | push | 5.1 | `OnboardingFeatureStepScreen` + `onboardingSteps` in `lib/shared/widgets/onboarding.dart`; same test |
| ✅ | `/onboarding/features/reports` | `onboarding/features/reports.tsx` | push | 5.1 | `OnboardingFeatureStepScreen` + `onboardingSteps` in `lib/shared/widgets/onboarding.dart`; same test |
| ✅ | `/onboarding/features/fleet` | `onboarding/features/fleet.tsx` | push | 5.1 | `OnboardingFeatureStepScreen` + `onboardingSteps` in `lib/shared/widgets/onboarding.dart`; same test |

## 4. Shared components

| Status | Legacy file | Flutter target | Phase | Notes |
|---|---|---|---|---|
| ✅ | `src/components/add-record-sheet.tsx` | `lib/shared/widgets/add_record_sheet.dart` (`showAddRecordSheet`) | 4 | Full port: legacy colours (dark tile colours literal, light from the palette), 1 or 2 columns by width and font scale, stretched rows, `can('create')` gate with the read-only hint, slide-up 240ms with reduced-motion skip. Forms open without vehicle context, as legacy. Checked against a render with the real fonts (the emulator was held by an unsnoozed safety prompt) Deliberate change (App UI design, 2026-12-26): Fuel and Expense are large filled cards at the bottom, nearest the thumb, under a compact grid of the other six (three across, two with large text); sans text throughout; no footer (close button and overlay close it). |
| ✅ | `src/components/app-brand-title.tsx` | `lib/shared/widgets/brand_text.dart` (`AppBrandTitle`) | 4 | |
| ✅ | `src/components/app-direction.tsx` | `lib/app/app.dart` (`MaterialApp.locale`) | 4 | No widget needed: the app locale sets `Directionality` for content and navigation together without remounting. `test/app/app_smoke_test.dart` checks Arabic runs right to left |
| ✅ | `src/components/app-lock-pin-reset.tsx` | `lib/shared/widgets/app_lock_pin_reset.dart` | 4 | A route dialog (`showGeneralDialog`) so it covers the whole screen from inside a card. Equal-height buttons, as RN's stretching row. No web branch. |
| ✅ | `src/components/attachment-field.tsx` | `lib/shared/widgets/attachment_field.dart` | 4 | Device access goes through `DeviceMedia` (`deviceMediaProvider`). Camera denial comes from image_picker's error instead of a permission request first, and the Android manifest drops CAMERA (the system camera intent needs none). |
| ✅ | `src/components/brand-text.tsx` | `lib/shared/widgets/brand_text.dart` | 4 | `hasProProvider` follows `purchasesProvider.hasPro` |
| ✅ | `src/components/charts/bar-chart.tsx` | `lib/shared/charts/bar_chart.dart` | 4 | `Row`/`Container` bars, shared scale, 6/2px floor; `test/shared/charts/charts_test.dart` (legacy had no test) |
| ✅ | `src/components/charts/bullet-chart.tsx` | `lib/shared/charts/bullet_chart.dart` | 4 | `CustomPaint` in the legacy 280-wide viewBox (meet scaling); bar and marker animate unless animations are disabled. Text uses the app font, where legacy's unstyled Text fell back to the system font |
| ✅ | `src/components/charts/donut-chart.tsx` | `lib/shared/charts/donut_chart.dart` | 4 | `CustomPaint` arcs matching the SVG dash segments (2px gaps). Caption keeps legacy's raw fractional total in the int plural string |
| ✅ | `src/components/charts/line-chart.tsx` | `lib/shared/charts/line_chart.dart` | 4 | `CustomPaint` in the 320×150 viewBox with meet scaling; touch tooltip kept. Web-only keyboard navigation dropped; focus index 0 still enlarges the first inner point as on native |
| ✅ | `src/components/date-field.tsx` | `lib/shared/widgets/form_fields.dart` (`DateField`) | 4 | Sunday-first grid; weekday/month names from intl `DateFormat` in the app language (legacy used `toLocaleDateString`). |
| ✅ | `src/components/driver-select-field.tsx` | `lib/shared/widgets/driver_select_field.dart` | 4 | Modal is a `showGeneralDialog`; the unused `manageRoute` prop is dropped |
| ✅ | `src/components/empty-screen.tsx` | `lib/shared/widgets/empty_screen.dart` | 4 | |
| ✅ | `src/components/expense-card.tsx` | `lib/shared/widgets/expense_card.dart` | 4 |  |
| ✅ | `src/components/fab.tsx` | `lib/shared/widgets/fab.dart` | 4 | A `PositionedDirectional`; place it in a Stack. Optional `label` for semantics. App UI design (2026-12-26): the floating button gave way to the header "+ Add" on the log lists (new "Logs" title row), maintenance, insurance and list editor; `Fab` stays for reuse. |
| ✅ | `src/components/form-field.tsx` | `lib/shared/widgets/form_fields.dart` (`AppFormField`) | 4 | Renamed: Flutter has its own `FormField`. Restyle (App UI design, 2026-12-26): each field is its own 20px card with the label inside, over a 17px value; date and time pickers match; a form adds up to an `accent` field on the amber fill (fuel total); form titles 26px with a 44px rounded close button; 56px save button. Fields that belong together share one card (`FieldGroup`: date beside time on every form, amount beside price on the fuel form); the fuel odometer is an `OdometerDrumField` (the brand drums over a hidden number field); list pickers carry their label inside. Deliberate change (owner request, 2026-12-26): every odometer and meter field is typed on `OdometerPad`, a PIN-style keypad sheet (the lock screen's keys, AppOdometerPad board) instead of the system keyboard; the first key replaces the old reading rather than extending it, Done with nothing typed keeps it, and readings accept a decimal key. The expense form follows its board: date, time and odometer in one card, the total on the accent fill, location, driver and payment in one card. The other forms follow theirs: service (title, date, time and odometer in one card; `FormTotalCard`; location, driver and payment in one card), reminder (due date, time and distance in one card), reading (the drum odometer first, then date, time, driver and note in one card), route (a From card and a To card: place, date, time, odometer), income (source, description and amount; odometer, payment and notes), insurance (provider and policy number; premium, deductible and coverage; start and end dates). Board pass (2026-12-26): inputs are borderless (danger edge on error, brand edge on the focused drum). |
| ✅ | `src/components/fuel-log-card.tsx` | `lib/shared/widgets/fuel_log_card.dart` | 4 | Font sizes capped through `scaledFontSize` |
| ✅ | `src/components/header-icon-button.tsx` | `lib/shared/widgets/screen_header.dart` (`HeaderIconButton`) | 4 | |
| ✅ | `src/components/kpi-card.tsx` | `lib/shared/widgets/kpi_card.dart` | 4 | `KpiCard` and `KpiStatCard`; band and tone logic is `kpiStatus` |
| ✅ | `src/components/language-selector.tsx` | `lib/shared/widgets/language_selector.dart` | 4 | Legacy order (en, es, ar, ru), which differs from `supportedLanguages`; `languageNames` now lives here. Select goes through `LanguageController.set` |
| ✅ | `src/components/list-select-field.tsx` | `lib/shared/widgets/list_select_field.dart` | 4 | The open picker follows the field through a `SearchAddPickerState` notifier. Board pass (2026-12-26): a plain chevron in place of the brand search square. |
| ✅ | `src/components/load-error.tsx` | `lib/shared/widgets/empty_screen.dart` (`LoadError`) | 4 | |
| ✅ | `src/components/logs-scaffold.tsx` | `lib/shared/widgets/logs_scaffold.dart` | 4 |  |
| ✅ | `src/components/main-tabs-header.tsx` | `lib/shared/widgets/main_tabs_header.dart` | 4 | Deliberate change (App UI design, 2026-12-26): one line, the screen's name at 28px bold, the mark (themed like the app icon) on the Garage only; the "myMovo - Free/Pro" line is gone (Pro status lives on Settings). |
| ✅ | `src/components/maintenance-due-banner.tsx` | — | 4 | Not ported: nothing in legacy renders it |
| ✅ | `src/components/multi-type-modal.tsx` | `lib/shared/widgets/multi_type_picker.dart` | 4 | A function, `showMultiTypePicker`, that mirrors the parent's selection while open. |
| ✅ | `src/components/onboarding-feature-step.tsx` | `lib/shared/widgets/onboarding.dart` | 4 | The progress bar fills over the 420 ms entrance (legacy 520 ms) |
| ✅ | `src/components/onboarding-skip-button.tsx` | `lib/shared/widgets/onboarding.dart` | 4 | Press spring as an `AnimatedScale` |
| ✅ | `src/components/radio-pressable.tsx` | inline `Semantics(inMutuallyExclusiveGroup, checked)` | 4 | On native it is only the radio role and checked state, which every call site (language selector, app settings, backup) sets. The rest is RN Web keyboard handling |
| ✅ | `src/components/record-timeline.tsx` | `lib/shared/widgets/record_timeline.dart` | 4 | Rows, rail, details, actions, monthly recaps; `extraActivityDetailRows` is legacy `ExtraActivityDetails`, shared with the record view. In-feed ad slots (`adPlacement`): a banner after every fifth record, never after the last Restyle (App UI design, 2026-12-26): no rail or bubbles; the records are rows of one card split by hairlines, a monthly recap (or an ad, when one can show) starts the next card. |
| ✅ | `src/components/reminder-card.tsx` | `lib/shared/widgets/reminder_card.dart` | 4 | Only `/ui-stress` uses it, as in legacy. Badge days use the UTC date, as legacy's `toISOString` |
| ✅ | `src/components/reminder-detail-board.tsx` | `lib/shared/widgets/reminder_detail_board.dart` | 4 | |
| ✅ | `src/components/reports/period-selector.tsx` | `lib/features/reports/ui/period_selector.dart` | 4 | Fading bottom sheet via `showGeneralDialog`; custom dates update live inside the sheet |
| ✅ | `src/components/reports/report-parts.tsx` | `lib/features/reports/ui/report_parts.dart` | 4 | Dynamic `t(`reports.*`)` keys resolve through generated `lib/l10n/report_strings.dart` (`tool/gen_report_strings.py`). Carousel cards sit edge to edge as in legacy, where `style={{gap}}` on the ScrollView never reached them |
| ✅ | `src/components/reports/reports-tab-bar.tsx` | `lib/features/reports/ui/reports_tab_bar.dart` | 4 | Brand segment painted inside the scroll content so it tracks the strip in both LTR and RTL; tested in Arabic too |
| ✅ | `src/components/reports/reveal.tsx` | `lib/features/reports/ui/reveal.dart` | 4 | `AnimatedBuilder` over a shared `Animation<double>` |
| ✅ | `src/components/reports/summary-grid.tsx` | `lib/features/reports/ui/summary_grid.dart` | 4 | `LayoutBuilder` replaces onLayout measuring Addition (App UI design, 2026-12-26): an `AnswerCard` above the KPI cards says the result in words ("You spent $127.73 more than you earned.") with earned and spent bars. |
| ✅ | `src/components/reports/tile-metrics.ts` | `lib/features/reports/ui/tile_metrics.dart` | 4 | Plus `widgetUnit` (legacy `byUnit?.[0]?.unit`) |
| ✅ | `src/components/reports/vehicle-selector-header.tsx` | `lib/shared/widgets/vehicle_selector_header.dart` | 4 | Shared with Reports. "Go to Garage" returns the pick through `garage_selection.dart` App UI design (2026-12-26): a compact pill (name and chevron) with an optional `trailing` beside it; share is a 14-radius square. |
| ✅ | `src/components/safety-check-popup.tsx` | `lib/shared/widgets/safety_check_popup.dart` | 4 | `test/shared/widgets/safety_check_popup_test.dart`. Once per app session, after each Garage load, for users who may edit. Outside taps do nothing and Back means "later", as RN Modal's `onRequestClose`. Fade skipped under reduced motion. Checked on the emulator |
| ✅ | `src/components/safety-checks-panel.tsx` | `lib/shared/widgets/safety_checks_panel.dart` | 4 | MaterialCommunityIcons glyphs come from `lib/app/mdi_icons.dart` (`tool/gen_mdi_icons.py`, legacy's font). The pulse honours reduced motion (`MediaQuery.disableAnimations`). The configure dialog is a `showGeneralDialog`. |
| ✅ | `src/components/screen-header.tsx` | `lib/shared/widgets/screen_header.dart` | 4 | `useScaledFontSize` caps are applied against the text scaler. Back pops, or `go(backTo)` with nothing to pop. Restyle (App UI design, 2026-12-26): 26pt title, 15pt subtitle, icon buttons are 14-radius squares on the card fill; `HeaderAddButton` ("+ Add" on the brand fill). |
| ✅ | `src/components/search-add-picker.tsx` | `lib/shared/widgets/search_add_picker.dart` | 4 |  |
| ✅ | `src/components/search-panel.tsx` | `lib/shared/widgets/search_panel.dart` | 4 | Range picker is a `showGeneralDialog` |
| ✅ | `src/components/segment-control.tsx` | `lib/shared/widgets/segment_control.dart` | 4 |  |
| ✅ | `src/components/swipeable-row.tsx` | `lib/shared/widgets/swipeable_row.dart` | 4 | Hand-rolled (no package): friction 2, 40px threshold, action on the end edge. |
| ✅ | `src/components/tab-bar.tsx` | `lib/app/shell.dart` | 4 | Floating pill bar, Ionicons, raised add button. The add sheet itself is still interim Deliberate change (App UI design, 2026-12-26): a rounded bar (radius 26) with the add button as an inline rounded square, and the first tab labelled "Garage". |
| ➖ | `src/components/theme-scope.tsx` | — | 4 | Replaced by ThemeData + AppPalette extension |
| ✅ | `src/components/time-field.tsx` | `lib/shared/widgets/form_fields.dart` (`TimeField`) | 4 |  |
| ✅ | `src/components/vehicle-dropdown.tsx` | `lib/shared/widgets/vehicle_dropdown.dart` | 4 | Picker with search past 5 vehicles. "Go to Garage" returns the pick through `garage_selection.dart`; `onSelect(id, returned)` carries a car created there, and each form adds it with `withReturnedVehicle` as legacy did Board pass (2026-12-26): the standard dropdown is a pill (name, chevron) with the odometer beside it; the Garage keeps the hero card. |
| ✅ | `src/components/vehicle-fuel-type-field.tsx` | `lib/shared/widgets/vehicle_fuel_type_field.dart` | 4 |  |
| ✅ | `src/components/vehicle-identity-board.tsx` | `lib/shared/widgets/vehicle_identity_board.dart` | 4 | `adjustsFontSizeToFit` on the plate is a `FittedBox(scaleDown)` Removed 2026-12-27: the vehicle details board pass draws the plate and odometer itself. |
| ✅ | `src/components/vehicle-selector-content.tsx` | `lib/shared/widgets/vehicle_dropdown.dart` (`VehicleSelectorContent`) | 4 | |
| ✅ | `src/components/vehicle-selector.tsx` | `lib/shared/widgets/vehicle_selector.dart` | 4 |  |

## 5. Hooks

| Status | Legacy file | Flutter target | Phase | Notes |
|---|---|---|---|---|
| ✅ | `src/hooks/useAppAlert.tsx` | `lib/shared/alert.dart` (`showAlert`, `showAlertButtons`) | 5 | Native `Alert.alert` semantics; the in-app web dialog has no Flutter counterpart (web target not shipped) |
| ✅ | `src/hooks/useDynamicType.ts` | `lib/shared/hooks/dynamic_type.dart` | 5 | `scaledFontSize` returns the size that renders at the capped value once Flutter's own text scaling applies; `useFontSizeClass` is dropped (unused) |
| ✅ | `src/hooks/useFocusTask.ts` | `lib/shared/focus_task.dart` (`FocusTask` mixin) | 5 | Same model as legacy: reload when the route is current again, 30 s timeout, stale results dropped by generation. The current route is the top pushed route (`visibleRoutePath`), because go_router's `push` leaves `uri` unchanged. Before that fix, screens did not reload after a form closed. |
| ✅ | `src/hooks/useFocusedInputScroll.ts` | — (framework) | 5 | Flutter scrolls a focused field into view itself (`EditableText` + the enclosing `Scrollable`) |
| ✅ | `src/hooks/useInactiveVehicleGuard.tsx` | `lib/shared/log_form/inactive_vehicle_guard.dart` | 5 | `InactiveVehicleGuard` (ChangeNotifier) plus `InactiveVehicleDialog`. The form calls `watchVehicle` when its vehicle changes. The dialog title falls back to the new `commonError` string (legacy showed the humanized missing key "Error"). |
| ✅ | `src/hooks/useKeyboardOverlap.ts` | — (framework) | 5 | `Scaffold.resizeToAvoidBottomInset` and `MediaQuery.viewInsets` cover it |
| ✅ | `src/hooks/useLogSubmission.tsx` | `lib/shared/log_form/log_submission.dart` | 5 | `LogSubmission` reads the live session at each step; `LogPermissionDeniedView`. |
| ✅ | `src/hooks/useLogValidation.tsx` | `lib/shared/log_form/log_validator.dart` | 5 | `LogValidator` plus `LogValidationDialog`, drawn inline over the form like RN's `<Modal visible>` (`InlineModal`). The acknowledgement's `draft_json` omits null fields. Missing strings humanize like i18next. |
| ✅ | `src/hooks/useOnboarding.ts` | `lib/app/onboarding.dart` (`onboardingProvider`) | 5 | Same AsyncStorage key, imported into preferences |
| ✅ | `src/hooks/useReducedMotion.ts` | `MediaQuery.disableAnimationsOf` | 5 | The OS "remove animations" setting, live; used by CheckIcon, onboarding, the safety popup |
| ✅ | `src/hooks/useRefuelingNotifications.native.ts` | `lib/app/notification_sync.dart` (`RefuelingNotificationSync`, started by `MyMovoApp`) | 5 | Syncs on start, every route change, resume, and changes to the refueling flag, reminder time or language; permission asked once per app session |
| ➖ | `src/hooks/useRefuelingNotifications.ts` | — | 5 | Platform stub / web variant; merged into the single Dart implementation |
| ✅ | `src/hooks/useResetStackOnEntry.ts` | `openLegacy` → `go` for tab routes | 5 | A tab destination (the maintenance screens) opens with `go`, which replaces the stack, so stale siblings can't build up |
| ✅ | `src/hooks/useTaskDuplicateCheck.tsx` | `lib/shared/log_form/task_duplicate_check.dart` | 5 | Controller plus `DuplicateCheckDialog`; Open existing does a `pushReplacement` (legacy `router.replace`) |
| ✅ | `src/hooks/useVehicleDeletion.tsx` | `lib/shared/hooks/vehicle_deletion.dart` | 5 | `VehicleDeletion` (state) and `VehicleDeletionDialog` |

## 6. Data layer (`src/db`)

| Status | Legacy file | Flutter target | Phase | Notes |
|---|---|---|---|---|
| ✅ | `src/db/activity.ts` | `lib/data/activity/activity.dart` (`ActivityRepository`, sealed `TimelineItem`), same test | 2 | Edit/view routes are go_router locations |
| ✅ | `src/db/app-lock.ts` | `lib/data/users/app_lock.dart` | 2 | The OS check is passed in, so tests fake it. |
| ✅ | `src/db/attention.ts` | `lib/data/attention/attention.dart`, `test/data/attention/{attention,reminder_workspace}_test.dart` | 2 | Log route returns a location string instead of `{pathname, params}`. Quirk kept: safety reminders are filtered out before they'd be labelled 'safety' |
| ✅ | `src/db/checklists.ts` | `lib/data/checklists/checklists.dart` (`ChecklistRepository`), same test | 2 | Run items now loaded in batches |
| ✅ | `src/db/database.ts` | lib/data/db/database.dart, schema.drift, schema_repair.dart, `lib/data/db/legacy_boot.dart` | 2 | Schema half: `repairSchema`. Data half (`legacy_boot.dart`, every launch, one transaction, legacy order): expense/maintenance item backfill (single-item case only), list seed, list drivers → `drivers`, `vehicle_drivers` links, default owner, checklist and reminder-template seeds gated on their version keys. `test/data/db/legacy_boot_test.dart`. **Deliberate change:** `vehicle_drivers` links only drivers that exist; a stale `vehicles.driver_id` made legacy fail every boot |
| ✅ | `src/db/drivers.ts` | `lib/data/drivers/drivers.dart` (`DriverRepository`, licence helpers), same test | 2 | The `driver` list facade (read, add, rename, delete, usage, source names) lives in `lib/data/lists/lists.dart`, checked against lists.ts. `ensureDriversSeededFromLists` (keeps a free legacy id) is in `legacy_boot.dart` |
| ✅ | `src/db/expenses.ts` | `lib/data/logs/expenses.dart` (`ExpenseRepository`), `test/data/logs/expenses_test.dart` | 2 | Legacy SQL and item rules kept. Quirk preserved: `categories` are pushed before `category`, so the first extra category becomes the primary |
| ✅ | `src/db/fleet.ts` | `lib/data/fleet/fleet.dart` | 2 | `FleetMonthPoint` carries the month as a `DateTime`; the screen formats the label. `fleetUnitLabel` is garage.tsx's `unitLabel` |
| ✅ | `src/db/fuelLogs.ts` | `lib/data/logs/fuel_logs.dart` (`FuelLogRepository`), `test/data/logs/fuel_logs_test.dart` | 2 | Legacy SQL kept, incl. repair metadata columns and the neighbour queries |
| ✅ | `src/db/incomes.ts` | `lib/data/logs/incomes.dart` (`IncomeRepository`, `summarizeIncomes`), same test | 2 | Quirk kept: odometer sync ignores incomes, so an income's reading never moves the vehicle |
| ✅ | `src/db/insurance.ts` | `lib/data/insurance/insurance.dart` | 2 | `active()` and `summary()` take an optional `today` for tests. |
| ✅ | `src/db/lists.ts` | `lib/data/lists/lists.dart` | 2 | Driver rename keeps the legacy quirk (clears the driver's other fields). `ensureSeeded` is not run at boot: both fresh and legacy installs are already at seed v2. |
| ✅ | `src/db/logSave.ts` | `lib/data/log_save.dart` | 2 |  |
| ✅ | `src/db/logTransaction.ts` | `lib/data/sql.dart` (`withLogTransaction`) | 2 | Drift's `transaction()` gives the serialized, FK-on, nest-as-savepoint behaviour legacy built by hand; the native-connection test has no Dart equivalent |
| ✅ | `src/db/logValidation.ts` | `lib/data/validation/validation_history.dart` | 2 | A JS `String(null)` category stays `'null'` (checklist runs without a template). |
| ✅ | `src/db/logValidationQueries.ts` | `lib/data/validation/validation_history.dart` | 2 | Same SQL. |
| ✅ | `src/db/maintenance.ts` | `lib/data/logs/maintenance.dart` (`MaintenanceRepository`), same test | 2 | Shares `line_items.dart` with expenses. Update overwrites payment method even when null (legacy) |
| ✅ | `src/db/maintenanceScheduleEngine.ts` | `lib/data/schedules/schedule_engine.dart`, `test/data/schedules/schedules_test.dart` | 2 | JS `Math.round` via `jsRound`; V8 day rollover kept in `utcDateMs` |
| ✅ | `src/db/maintenanceScheduleNotifications.ts` | `lib/data/schedules/schedule_reminders.dart`, same test | 2 | |
| ✅ | `src/db/maintenanceSchedules.ts` | `lib/data/schedules/schedules.dart` (`ScheduleRepository`), same test | 2 | `create`/`update` return null for legacy `no_trigger` |
| ✅ | `src/db/query-options.ts` | `lib/data/sql.dart` (`DateBounds`, `itemQueryBatchSize`) | 2 | |
| ✅ | `src/db/readings.ts` | `lib/data/logs/readings.dart` (`ReadingRepository`), `test/data/logs/readings_maintenance_test.dart` | 2 | Not transactional, as legacy |
| ✅ | `src/db/reminderLogging.ts` | `lib/data/reminders/reminder_logging.dart`, `test/data/reminders/reminder_logging_test.dart` | 2 | `reminderLogRoute` returns a location string. The lazy `CREATE TABLE IF NOT EXISTS reminder_log_links` is dropped: `repairSchema` adds the table at open. Errors are `ReminderLogException`. **Deliberate change:** a fuel log completes its reminder without a `reminder_log_links` row (legacy put its id in `maintenance_id`, breaking the foreign key) |
| ✅ | `src/db/reminders.ts` | `lib/data/reminders/reminders.dart` (`ReminderRepository`), `test/data/reminders/reminders_test.dart` | 2 | Status/kind/frequency kept as unvalidated strings, as legacy. Completion dates stay UTC (`toISOString`), as legacy. `reminderScheduleId` lives here as `Reminder.scheduleId` |
| ✅ | `src/db/routes.ts` | `lib/data/logs/routes.dart` (`RouteRepository`), `test/data/activity/activity_test.dart` | 2 | Routes don't touch the odometer (legacy) |
| ✅ | `src/db/safetyChecks.ts` | `lib/data/safety/safety_checks.dart`, `test/data/attention/attention_test.dart` | 2 | |
| ✅ | `src/db/settings.ts` | `lib/data/settings/app_settings.dart` | 2 | Same keys and text encoding, so legacy-rn reads Flutter writes. `saveSettings` now runs in one transaction |
| ✅ | `src/db/startup.ts` | `lib/data/db/legacy_boot.dart` (`runLegacyBootStepsForStartup`), called from `prepareSession` | 2 | One retry for busy/locked; anything else reaches the startup error screen. No explicit close: the error screen owns the app from there |
| ✅ | `src/db/taskDuplicates.ts` | `lib/data/reminders/task_duplicates.dart` | 2 | NFD via `unorm_dart`, as JS `normalize('NFD')` |
| ✅ | `src/db/users.ts` | `lib/data/users/users.dart` | 2 | Fails closed, as legacy. `ensureDefaultOwner` runs on every launch from `prepareSession`. An omitted PIN on update is the `_keep` default, standing in for legacy `undefined`. |
| ✅ | `src/db/vehicles.ts` | `lib/data/vehicles/vehicles.dart` (`VehicleRepository`), `test/data/vehicles/vehicles_test.dart` | 2 | Legacy SQL kept. `undefined` vs `null` in updates is `VehiclePatch` + `Patch(value)`. Odometer is `num` (legacy wrote JS numbers into an INTEGER column) |

## 7. Domain logic (`src/reports`, `src/utils`)

| Status | Legacy file | Flutter target | Phase | Notes |
|---|---|---|---|---|
| ✅ | `src/reports/dataset.ts` | `lib/domain/reports/dataset.dart` | 3 | |
| ✅ | `src/reports/expense.ts` | `lib/domain/reports/expense.dart`, `test/domain/reports/expense_test.dart` | 3 | Odometer sampling now shared in `series.dart` (legacy repeated it in General and Expense) |
| ✅ | `src/reports/general.ts` | `lib/domain/reports/general.dart`, `test/domain/reports/general_test.dart` | 3 | |
| ✅ | `src/reports/income.ts` | `lib/domain/reports/income.dart`, `test/domain/reports/income_test.dart` | 3 |  |
| ✅ | `src/reports/pdf-document.ts` | `lib/features/reports/pdf_document.dart` | 3 | In `features/` because it formats through `AppFormat` and `fullValue`. Same HTML and CSS |
| ✅ | `src/reports/reading.ts` | `lib/domain/reports/reading.dart`, `test/domain/reports/reading_test.dart` | 3 | |
| ✅ | `src/reports/refueling.ts` | `lib/domain/reports/refueling.dart`, `test/domain/reports/refueling_test.dart` | 3 | Donut ties break by code-point label order (legacy `localeCompare`); only matters for equal totals |
| ✅ | `src/reports/route.ts` | `lib/domain/reports/route.dart`, `test/domain/reports/route_test.dart` | 3 | |
| ✅ | `src/reports/schedules.ts` | `lib/domain/reports/schedules.dart`, `test/domain/reports/schedules_test.dart` | 3 | |
| ✅ | `src/reports/series.ts` | `lib/domain/reports/series.dart` | 3 | Adds `stableSorted`: legacy relied on JS's stable sort, which Dart's `List.sort` does not promise. `ranked` breaks ties by code unit, where legacy used `localeCompare` |
| ✅ | `src/reports/service.ts` | `lib/domain/reports/service.dart`, `test/domain/reports/service_test.dart` | 3 |  |
| ✅ | `src/reports/types.ts` | `lib/domain/reports/types.dart` | 3 | `Widget` is `ReportWidget`; `ChartSpec` is a sealed class; `VehicleScope` holds a nullable vehicle id |
| ✅ | `src/reports/vehicle-comparison.ts` | `lib/domain/reports/vehicle_comparison.dart`, `test/domain/reports/vehicle_comparison_test.dart` | 3 | |
| ✅ | `src/utils/activity-spend.ts` | `lib/data/activity/dashboard.dart`, `test/data/attention/attention_test.dart` | 3 | |
| ✅ | `src/utils/app-version.ts` | `lib/app/app_version.dart` (`appVersionProvider`) | 3 | Reads `package_info_plus`; the footer is `lib/shared/widgets/app_footer.dart`. |
| ✅ | `src/utils/attachment-export.ts` | `lib/core/utils/attachment_export.dart` | 3 | Android "download" uses file_picker's save dialog (SAF create-document) for the folder picker plus copy. |
| ➖ | `src/utils/attachment-export.web.ts` | — | 3 | Web target dropped or deferred (plan §6) |
| ✅ | `src/utils/dashboard-efficiency.ts` | `lib/data/activity/dashboard.dart`, `test/data/attention/attention_test.dart` | 3 | |
| ✅ | `src/utils/date.ts` | `lib/core/dates.dart` | 3 | Plus `jsRound` and `utcDateMs` (JS semantics) |
| ✅ | `src/utils/format.ts` | `lib/app/format.dart` (`AppFormat`), `lib/shared/labels.dart`, `lib/shared/meter_labels.dart`; `test/app/format_test.dart`, `test/shared/labels_test.dart` | 3 | Numbers match ICU `toLocaleString` (480 cases generated with node). Translated helpers (`usageMeterLabel`, `fuelTypeLabel`, `formatTypeName`) take `AppLocalizations`; plurals come from the ARB files as i18next's did |
| ✅ | `src/utils/log-validation.ts` | `lib/data/validation/log_validation.dart` | 3 | Stable sorts, like JS. Local-time `Date.parse` for trip speed; `Math.max(1, NaN)` stays NaN. |
| ✅ | `src/utils/monthly-recap.ts` | `lib/data/activity/monthly_recap.dart` | 3 | |
| ✅ | `src/utils/photo.ts` | `lib/core/utils/photo.dart` | 3 | Stored as absolute `file://` URIs, as expo did; read back through `LegacyFiles.resolve`. |
| ➖ | `src/utils/photo.web.ts` | — | 3 | Web target dropped or deferred (plan §6) |
| ✅ | `src/utils/read-timeout.ts` | `lib/core/utils/read_timeout.dart` | 3 |  |
| ✅ | `src/utils/record-filter.ts` | `lib/data/activity/dashboard.dart`, `lib/data/activity/record_search.dart` | 3 | `matchesTimelineItem` lists each record's legacy fields explicitly (legacy flattened the JS object) and takes its translated labels as `RecordSearchLabels` |
| ✅ | `src/utils/share-app.ts` | `lib/features/settings/settings_screen.dart` (`_share`, `appStoreUrl`) over `DeviceMedia.shareText` | 3 | Same title and `message\nURL` text; its only caller is Settings. The web branch (navigator.share, clipboard) is dropped with the web target. Tested in `settings_screen_test.dart` |
| ✅ | `src/utils/share-report-pdf.ts` | `lib/shared/share_report_pdf.dart` | 3 | `printing` `convertHtml` (A4) + `DeviceMedia.share`; print dialog when sharing is unavailable |
| ➖ | `src/utils/share-report-pdf.web.ts` | — | 3 | Web target dropped or deferred (plan §6) |

## 8. App state, i18n, theme (`src/context`, `src/i18n`, `src/lib`)

| Status | Legacy file | Flutter target | Phase | Notes |
|---|---|---|---|---|
| ✅ | `src/context/session.tsx` | `lib/app/session.dart` (`sessionProvider`), `test/app/session_test.dart` | 1 | Loaded before the first frame, so `can()` is synchronous from frame one; fails closed when not loaded. Same load, sign-in, sign-out, lock toggle and PIN reset rules (personal mode only with no lock and no session id) |
| ✅ | `src/context/settings.tsx` | `lib/app/providers.dart` (`settingsProvider`, `themePreferenceProvider`) | 1 | `update`/`reload` as legacy; palette comes from the theme extension |
| ✅ | `src/i18n/formatting.ts` | `lib/app/format.dart` | 1 | `formatNumber`/`formatInteger`/`getActiveLocaleTag` ported. `formatCurrency`, `formatDate`, `formatTime` and `formatRelativeTime` are not called anywhere in legacy, so they are not ported |
| ✅ | `src/i18n/index.ts` | lib/app/app.dart (localizationsDelegates) | 1 | Fallback to en is gen-l10n default |
| ✅ | `src/i18n/languageService.ts` | `lib/app/language.dart`, `lib/app/providers.dart` (`LanguageController`) | 1 | RTL comes from `Directionality` via the locale; no I18nManager equivalent needed |
| ✅ | `src/i18n/layoutDirection.ts` | Directionality from locale (no restart needed) | 1 |  |
| ✅ | `src/i18n/resources.ts` | lib/l10n/app_*.arb (tool/i18n_to_arb.dart) | 1 |  |
| ✅ | `src/i18n/types.ts` | `lib/app/language.dart` (`supportedLanguages`) | 1 |  |
| ✅ | `src/i18n/useAppTranslation.ts` | AppLocalizations.of(context); key map in tool/i18n_key_map.json | 1 |  |
| ✅ | `src/lib/add-record-navigation.ts` | lib/app/shell.dart (addRecordRoutes) | 1 |  |
| ✅ | `src/lib/garage-selection.ts` | `lib/core/garage_selection.dart` | 1 | Used by `VehicleDropdown` and `VehicleSelectorHeader`. The header applies the pick at once (legacy waited for refocus) |
| ✅ | `src/lib/input-surface.ts` | `lib/shared/widgets/form_fields.dart` (`inputSurface`) | 1 |  |
| ➖ | `src/lib/nativewind-interop.ts` | — | 1 | NativeWind only |
| ➖ | `src/lib/svg.ts` | — | 1 | react-native-svg re-export; Flutter uses CustomPainter/flutter_svg |
| ➖ | `src/lib/svg.web.ts` | — | 1 | web variant |
| ✅ | `src/lib/theme.ts` | `lib/app/theme.dart` | 1 | Palette, chart colours, status colours, theme preference |
| ✅ | `src/lib/widget-navigation.ts` | `lib/core/widget_navigation.dart` | 1 |  |

## 9. Platform services (`src/services`, `src/backup`, `src/ads`, `src/purchases`)

| Status | Legacy file | Flutter target | Phase | Notes |
|---|---|---|---|---|
| ✅ | `src/services/device-owner-auth.native.ts` | `lib/core/services/device_owner_auth.dart` | 6 | `local_auth` 3, passcode fallback on. "No enrolled level" maps to `isDeviceSupported() == false`; `LocalAuthException` codes for missing credentials/hardware map to `unavailable`, the rest to `cancelled`; any other error fails closed. Needs `FlutterFragmentActivity` and AppCompat launch themes (section 11). |
| ➖ | `src/services/device-owner-auth.ts` | — | 6 | Platform stub / web variant; merged into the single Dart implementation |
| ✅ | `src/services/notifications.ts` | `lib/core/services/notifications.dart` (`ReminderNotifications`, `NotificationPort`) | 6 | flutter_local_notifications. Int ids by range (date reminders = reminder id, refueling 1e9+vehicle, due-now 1.5e9+reminder) instead of expo's string ids. Exact alarms only when the OS allows, as expo. No tap handler, as legacy. Garage and Reminders run `refreshReminderNotifications` after each load |
| ✅ | `src/services/refueling-notifications.ts` | `lib/core/services/notifications.dart` (`RefuelingNotifications`) | 6 | Same query, signature state in `app_settings`, serialised reconciles. Checked on the emulator: permission prompt, channel, alarm at last refuel + 7 days 09:00 |
| ✅ | `src/backup/confirm-restore.ts` | `lib/data/backup/confirm_restore.dart` | 6 |  |
| ✅ | `src/backup/crypto.ts` | `lib/data/backup/crypto.dart` | 6 |  |
| ✅ | `src/backup/index.ts` | `lib/data/backup/backup.dart` | 6 | `BackupService` (export, safety backup, inspect, restore) plus `parseBackupFile`, `validatePayload`, `applyRestore`. An optional table that is present but not a list is an error here (legacy crashed on it) |
| ✅ | `src/backup/store.ts` | `lib/data/backup/store.dart` | 6 |  |
| ➖ | `src/backup/store.web.ts` | — | 6 | Web target dropped or deferred (plan §6) |
| ✅ | `src/backup/tables.ts` | `lib/data/backup/tables.dart` | 6 |  |
| ✅ | `src/backup/types.ts` | `lib/data/backup/types.dart` | 6 |  |
| ✅ | `src/ads/config.ts` | `lib/core/platform/ads/config.dart` | 6 | Same app ID and units; `testBannerId` is RN's `TestIds.BANNER` |
| ✅ | `src/ads/context.ts` | `lib/core/platform/ads/ads.dart` (`AdsState`, `adsProvider`) | 6 | Off-Android `adsSdkProvider` is null, which is legacy's `disabledAds` |
| ✅ | `src/ads/dashboard-banner.android.tsx` | `lib/core/platform/ads/ad_widgets.dart` (`InlineAdBanner`) | 6 | google_mobile_ads inline adaptive banner, width − 32, max 100, non-personalised, test unit in debug. Focus is the route being current with its tab visible (TickerMode). The platform view sits behind `adViewBuilderProvider` for tests. Emulator: the test banner renders on the Garage after consent |
| ➖ | `src/ads/dashboard-banner.tsx` | — | 6 | Platform stub / web variant; merged into the single Dart implementation |
| ✅ | `src/ads/privacy-options.tsx` | `lib/core/platform/ads/ad_widgets.dart` (`AdPrivacyOptions`) | 6 | In Settings (first section) and Privacy (after the intro), only when UMP requires it |
| ✅ | `src/ads/provider.android.tsx` | `lib/core/platform/ads/ads.dart` (`AdsController`) | 6 | Same order: consent, then initialise once; coalesced starts; fail closed and retry later |
| ➖ | `src/ads/provider.tsx` | — | 6 | Platform stub / web variant; merged into the single Dart implementation |
| ✅ | `src/ads/sdk.android.ts` | `lib/core/platform/ads/ads.dart` (`AdsSdk`, `GoogleAdsSdk`) | 6 | `gatherConsent` is UMP `requestConsentInfoUpdate` + `loadAndShowConsentFormIfRequired` |
| ✅ | `src/purchases/context.ts` | `lib/core/platform/purchases/context.dart` | 6 | SDK types are reduced to `StoreCustomer` (the `pro` entitlement) and `StorePackage`, so screens and tests don't touch the SDK. |
| ✅ | `src/purchases/provider.tsx` | `lib/core/platform/purchases/provider.dart`, `store.dart` | 6 | `purchases_flutter` behind a `StoreClient` interface. Same key, Android only, refresh on launch/resume/each minute, customer-info listener, cancel returns false. Checked on the emulator (no Play billing there): plans unavailable and the retry error show as legacy; no refresh loop. |

## 10. Tests

Every legacy test needs a Dart counterpart or a reason it was dropped (plan §7).

| Status | Legacy test | Dart counterpart | Notes |
|---|---|---|---|
| ✅ | `test/integration/authz/pin-reset.test.ts` | `test/data/users/app_lock_test.dart` | |
| ✅ | `test/integration/authz/session.test.tsx` | `test/app/session_test.dart` | Plus unknown-role and sign-in cases. |
| ✅ | `test/integration/backup/delete-file.test.ts` | `test/data/backup/backup_test.dart` | |
| ✅ | `test/integration/backup/restore.test.ts` | `test/data/backup/backup_test.dart` | Real SQLite in memory, real files in a temp dir |
| ✅ | `test/integration/db/activity.test.ts` | `test/data/activity/activity_feed_test.dart` |  |
| ✅ | `test/integration/db/adblue.test.ts` | `test/data/safety/adblue_test.dart` |  |
| ✅ | `test/integration/db/attachment-roundtrip.test.ts` | `test/data/attachment_roundtrip_test.dart` | The old-install case drops the columns from a real file DB and reopens it twice through `repairSchema` |
| ✅ | `test/integration/db/attention.test.ts` | `test/data/attention/attention_test.dart` | |
| ✅ | `test/integration/db/driver-deletion.test.ts` | `test/data/drivers/driver_deletion_test.dart` |  |
| ✅ | `test/integration/db/fixed-fuel-types.test.ts` | `test/data/lists/lists_test.dart` | |
| ✅ | `test/integration/db/fleet.test.ts` | `test/data/fleet/fleet_test.dart` | Plus driver rollup and monthly totals |
| ✅ | `test/integration/db/insurance.test.ts` | `test/data/insurance/insurance_test.dart` | | Schema-column checks are covered by the schema parity test. |
| ✅ | `test/integration/db/log-saving-atomic.test.ts` | `test/data/logs/log_saving_atomic_test.dart` |  |
| ✅ | `test/integration/db/log-search.test.ts` | `test/data/activity/record_search_test.dart` | |
| ✅ | `test/integration/db/log-validation-context.test.ts` | `test/data/validation/validation_history_test.dart` | The "no notes/attachments" check is enforced by the `LogDraft` type itself. |
| ✅ | `test/integration/db/log-validation.test.ts` | `test/data/validation/validation_history_test.dart` | |
| ✅ | `test/integration/db/log-vehicle-selection.test.ts` | `test/data/logs/log_vehicle_selection_test.dart` |  |
| ✅ | `test/integration/db/migrations.test.ts` | `test/data/db/migrations_test.dart`, `test/data/db/legacy_boot_test.dart`, `test/data/legacy_schema_parity_test.dart` | Boot idempotency, foreign keys, the legitimate-zero backfill cases, driver list migration, no checklist resurrection, fuel repair columns. The DB name is in `frozen_identifiers_test.dart` |
| ✅ | `test/integration/db/reminder-logging.test.ts` | `test/data/reminders/reminder_logging_test.dart` | |
| ✅ | `test/integration/db/reminder-workspace.test.ts` | `test/data/attention/reminder_workspace_test.dart` | |
| ✅ | `test/integration/db/report-query-bounds.test.ts` | `test/data/logs/report_query_bounds_test.dart` | Drift can't spy on statements the way Jest did, so the 500-id batching is checked through `itemQueryBatchSize` and 1,101 records loading with their items |
| ✅ | `test/integration/db/safety-checks.test.ts` | `test/data/attention/attention_test.dart` (safety checks group) | |
| ✅ | `test/integration/db/safety-popup.test.ts` | `test/data/safety/safety_popup_test.dart` |  |
| ✅ | `test/integration/db/startup-simulation.test.ts` | `test/data/db/legacy_boot_test.dart` | The orphan-driver case now asserts startup succeeds (deliberate change). Malformed-schema and page-capacity cases are covered by `repairSchema` and the startup error screen rather than re-run here |
| ✅ | `test/integration/db/unified-tasks.test.ts` | `test/data/attention/unified_tasks_test.dart` |  |
| ✅ | `test/integration/db/vehicle-scope.test.ts` | `test/data/logs/vehicle_scope_test.dart` |  |
| ✅ | `test/integration/db/widget-queries.test.ts` | `test/integration/db/widget_queries_test.dart` | Runs the packaged SQL (`android/app/src/main/assets/`) against the Flutter schema, and checks it is legacy's plus only the safety-check filter |
| ✅ | `test/integration/notifications/refueling.test.ts` | `test/core/services/notifications_test.dart` | |
| ✅ | `test/integration/onboarding/first-run.test.tsx` | `test/features/onboarding/onboarding_test.dart` | |
| ✅ | `test/migration-export/schema-export.test.ts` | — | Exporter for Flutter fixtures, not a regression test |
| ✅ | `test/migration-export/backup-export.test.ts` | — | Exporter: v1 backup fixtures for `test/data/backup/legacy_files_test.dart` |
| ✅ | `test/migration-export/flutter-backup-import.test.ts` (new) | — | Legacy restores the Flutter-written fixtures from `test/data/backup/flutter_files_test.dart` |
| ✅ | `test/unit/ads/banner.test.tsx` | `test/core/platform/ads/ads_test.dart` | |
| ✅ | `test/unit/ads/consent.test.tsx` | `test/core/platform/ads/ads_test.dart` | |
| ✅ | `test/unit/backup/crypto.test.ts` | `test/data/backup/crypto_test.dart` | Base64 helpers are `dart:convert`'s, not re-tested |
| ➖ | `test/unit/backup/store-web.test.ts` | — | Web target |
| ✅ | `test/unit/components/add-record-sheet.test.tsx` | `test/shared/widgets/add_record_sheet_test.dart` | |
| ✅ | `test/unit/components/app-lock-pin-reset.test.tsx` | `test/features/settings/users_screen_test.dart` | The web-hiding case is dropped (no web build). |
| ✅ | `test/unit/components/attachment-field.test.tsx` | `test/shared/attachment_field_test.dart` | The web-only case is dropped (plan §6). |
| ✅ | `test/unit/components/backup-actions.test.tsx` | `test/features/settings/backup_screen_test.dart` | Plus export, share and pick cases |
| ✅ | `test/unit/components/dashboard-checklist.test.tsx` | `test/shared/widgets/checklist_details_test.dart` |  |
| ✅ | `test/unit/components/garage-form-return.test.tsx` | `test/core/garage_selection_test.dart`, `test/features/logs/income_form_screen_test.dart` | The form half drives the real picker and Garage list |
| ✅ | `test/unit/components/garage-loading.test.tsx` | `test/features/vehicles/garage_list_screen_test.dart` | DB failure simulated by renaming the vehicles table |
| ✅ | `test/unit/components/inactive-vehicle-guard.test.tsx` | `test/shared/log_form_test.dart` | |
| ✅ | `test/unit/components/log-validation.test.tsx` | `test/shared/log_form_test.dart` | |
| ✅ | `test/unit/components/reminder-card.test.tsx` | `test/shared/widgets/reminder_card_test.dart` | |
| ✅ | `test/unit/components/rtl-layout.test.tsx` | `test/shared/widgets/rtl_layout_test.dart` | Direction flips both ways without remounting; header actions sit at the end in both directions |
| ✅ | `test/unit/components/search-add-picker.test.tsx` | `test/shared/form_fields_test.dart` | Runs against the real seeded lists instead of mocks. |
| ✅ | `test/unit/components/vehicle-deletion.test.tsx` | `test/shared/vehicle_deletion_test.dart` | Drives the state directly instead of a harness widget; `test/features/vehicles/cars_screen_test.dart` covers the dialog. |
| ✅ | `test/unit/components/vehicle-fuel-required.test.tsx` | `test/features/vehicles/vehicle_form_screen_test.dart`, `test/features/onboarding/onboarding_test.dart` |  |
| ✅ | `test/unit/components/vehicle-photo-preview.test.tsx` | `test/features/vehicles/vehicle_photo_preview_test.dart` |  |
| ✅ | `test/unit/components/widget-entry.test.tsx` | `test/features/vehicles/widget_entry_screen_test.dart` | Checks the real navigation stack instead of a mocked `replace`. |
| ✅ | `test/unit/components/widget-unlock.test.tsx` | `test/features/settings/lock_screen_test.dart` | Runs through the real router and redirect instead of a mocked router. |
| ✅ | `test/unit/db/log-transaction-native.test.ts` | `test/data/log_transaction_test.dart` | Legacy's hand-built second connection and BEGIN IMMEDIATE is drift's job; checked as behaviour: foreign keys on, a nested call joins, a failure rolls back |
| ✅ | `test/unit/db/maintenance-schedules.test.ts` | `test/data/schedules/schedules_test.dart` | All 52 legacy cases, grouped into 18 tests; the table-columns case is in `legacy_schema_parity_test.dart` |
| ✅ | `test/unit/db/startup.test.ts` | `test/data/db/legacy_boot_test.dart` | |
| ✅ | `test/unit/db/users-authz.test.ts` | `test/data/users/users_test.dart` | Unmapped role strings can't reach `can()` in Dart: the enum rules them out. |
| ✅ | `test/unit/hooks/app-alert.test.tsx` | `test/features/settings/backup_screen_test.dart` | Web-only dialog cases; the restore double confirmation they drive is covered there |
| ✅ | `test/unit/hooks/dynamic-type.test.tsx` | `test/shared/focus_task_test.dart` (clamp case) | The JS `window.matchMedia` crash it guards can't occur in Dart; the cap is tested instead |
| ✅ | `test/unit/hooks/focused-input-scroll.test.tsx` | — | Framework behaviour (see the hook row) |
| ✅ | `test/unit/hooks/keyboard-overlap.test.tsx` | — | Framework behaviour (see the hook row) |
| ✅ | `test/unit/hooks/log-submission.test.tsx` | `test/shared/log_form_test.dart` | Plus a role revoked mid-save rolling the write back. |
| ✅ | `test/unit/hooks/refueling-notifications.test.tsx` | `test/app/notification_sync_test.dart` | |
| ✅ | `test/unit/hooks/useFocusTask.test.tsx` | `test/shared/focus_task_test.dart` | Porting it found that `FocusTask` never loaded without a router; fixed |
| ✅ | `test/unit/hooks/useOnboarding-initial-load.test.tsx` | `test/features/onboarding/onboarding_test.dart` | |
| ✅ | `test/unit/hooks/useOnboarding.test.tsx` | `test/features/onboarding/onboarding_test.dart` | |
| ✅ | `test/unit/i18n/language-switch.test.tsx` | `test/features/settings/language_screen_test.dart` | Drives the selector UI instead of the hook; also checks the settings mirror |
| ✅ | `test/unit/i18n/rtl-direction.test.ts` | `test/app/rtl_direction_test.dart` | Direction comes from the locale; forceRTL and web `document.dir` have no counterpart |
| ✅ | `test/unit/lib/widget-navigation.test.ts` | `test/core/widget_navigation_test.dart` | |
| ✅ | `test/unit/purchases/entitlements.test.ts` | `test/core/platform/purchases_context_test.dart` | |
| ✅ | `test/unit/purchases/provider.test.tsx` | `test/core/platform/purchases_provider_test.dart` | |
| ✅ | `test/unit/reports/expense.test.ts` | `test/domain/reports/expense_test.dart` | |
| ✅ | `test/unit/reports/general.test.ts` | `test/domain/reports/general_test.dart` | |
| ✅ | `test/unit/reports/income.test.ts` | `test/domain/reports/income_test.dart` | |
| ✅ | `test/unit/reports/pdf-document.test.ts` | `test/features/reports/pdf_document_test.dart` | Real formatters instead of mocks; plus an empty-chart and ring-offset case |
| ✅ | `test/unit/reports/reading.test.ts` | `test/domain/reports/reading_test.dart` | |
| ✅ | `test/unit/reports/refueling.test.ts` | `test/domain/reports/refueling_test.dart` | |
| ✅ | `test/unit/reports/reports-tab-bar.test.tsx` | `test/features/reports/reports_tab_bar_test.dart` | Plus an RTL case and `report_ui_helpers_test.dart` |
| ✅ | `test/unit/reports/route.test.ts` | `test/domain/reports/route_test.dart` | |
| ✅ | `test/unit/reports/schedules.test.ts` | `test/domain/reports/schedules_test.dart` | |
| ✅ | `test/unit/reports/service.test.ts` | `test/domain/reports/service_test.dart` | |
| ✅ | `test/unit/reports/vehicle-comparison.test.ts` | `test/domain/reports/vehicle_comparison_test.dart` | |
| ✅ | `test/unit/services/device-owner-auth.test.ts` | `test/core/services/device_owner_auth_test.dart` | The web-stub case is dropped (no web build). |
| ✅ | `test/unit/utils/activity-spend.test.ts` | `test/data/attention/attention_test.dart` | |
| ✅ | `test/unit/utils/attachment-export.test.ts` | `test/core/utils/attachment_export_test.dart` | The failed-copy cleanup case doesn't apply: the save dialog writes the bytes itself. |
| ✅ | `test/unit/utils/dashboard-efficiency.test.ts` | `test/data/attention/attention_test.dart` | |
| ✅ | `test/unit/utils/format-compact.test.ts` | `test/app/format_conversion_test.dart` |  |
| ✅ | `test/unit/utils/format-conversion.test.ts` | `test/app/format_conversion_test.dart` |  |
| ✅ | `test/unit/utils/log-validation.test.ts` | `test/data/validation/log_validation_test.dart` | |
| ✅ | `test/unit/utils/monthly-recap.test.ts` | `test/data/activity/monthly_recap_test.dart` | |
| ✅ | `test/unit/utils/share-report-pdf.test.ts` | `test/shared/share_report_pdf_test.dart` | |

## 11. Native, build and store

| Status | Item | Legacy source | Notes |
|---|---|---|---|
| ✅ | Android home-screen widgets (`.widget.VehicleWidgetProvider`, `.widget.QuickLogWidgetProvider`) | `legacy-rn/native/vehicle-widget/`, `legacy-rn/plugins/with-vehicle-widget.js` | Kotlin, resources and SQL copied unchanged into `android/app/src/main/{kotlin/mymovo/mypp/widget,res,assets}`; receivers and the configure activity registered as the plugin did; `MainActivity.onStop` refreshes them. Emulator: both appear in the picker, the chooser lists the car from `vehico.db`, the Reminders widget shows its reminders, and a tap opens that car's Reminders tab. Deliberate change: the reminder SQL now skips safety-check reminders (legacy listed them on the widget while the Reminders tab hid them); it is otherwise legacy's SQL, which the test checks |
| ✅ | Widget deep links (closed destination set) | `src/lib/widget-navigation.ts` | Destination set, unlock resume and the `/widget` screen; checked end to end from a placed widget on the emulator |
| ✅ | Release signing from `.credentials/android/signing.json` | `legacy-rn/plugins/with-android-play-compliance.js` | `android/app/build.gradle.kts`: same file and fields (keystore relative to the JSON). Absent → release left unsigned, as legacy. No credentials on this machine yet, so a Play-signed build is still to do |
| ✅ | R8 minify + resource shrinking, ProGuard rules for plugins | same | `proguard-android-optimize.txt` + `android/app/proguard-rules.pro`: widget classes kept by name; Room's generated databases kept (WorkManager, from play-services-ads, crashed at launch without it). Release lint pass off (crashes inside two plugins). Emulator: the R8 build installs over the debug build, opens the existing data, loads ads and the widget keeps its car |
| ✅ | Edge-to-edge system bars (no deprecated status/nav bar colour items) | same | targetSdk 36 enforces edge-to-edge; `styles.xml` has no `statusBarColor`/`navigationBarColor` and `lib/` sets no bar colours |
| ✅ | iOS scene lifecycle | `app.json` → `./plugins/withIosSceneLifecycle` | The plugin file is missing from legacy, but the Flutter iOS template already uses UIScene (`UIApplicationSceneManifest`, `SceneDelegate`, `FlutterImplicitEngineDelegate`) |
| ✅ | Notification channel `reminders` (same ID), icon, colour `#127774` | `app.json` expo-notifications | Channel name, importance, vibration and light from legacy `configureNotifications`; small icon `notification_icon` from `mymovo-monochrome.png`; accent `#127774` (app.json; the `#208AEF` noted here before was wrong). Manifest: POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED, the plugin's receivers. compileSdk 37 (plugin requirement), targetSdk unchanged |
| ✅ | Biometric PIN reset: `MainActivity` is a `FlutterFragmentActivity` (same class name and package), pre-v31 launch/normal themes have AppCompat parents (local_auth crashes on Android ≤ 8 otherwise; minSdk 24), iOS `NSFaceIDUsageDescription` | `app.json` expo-local-authentication | Face ID text copied verbatim. `USE_BIOMETRIC` comes from the plugin's manifest. Checked: the app boots on the emulator with the new activity and themes. |
| ✅ | Permission strings (photos, camera) | `app.json` expo-image-picker | Verbatim in `ios/Runner/Info.plist`; Android's image_picker needs no permission |
| ✅ | AdMob app ID in manifest, UMP consent | `src/ads/config.ts` | Same IDs; `DELAY_APP_MEASUREMENT_INIT` as app.json. iOS Info.plist carries legacy's test `GADApplicationIdentifier` (ads stay Android-only) |
| 🟨 | RevenueCat key and entitlement | `src/purchases/provider.tsx` | Same public key and `pro` entitlement in code. Pro users keeping Pro needs a check on a Play-enabled device (row below). |

## 12. Data continuity checks (plan §4)

| Status | Check | Notes |
|---|---|---|
| ✅ | Fresh legacy DB opens in place, no row loss, no duplicate seeds | `test/data/legacy_schema_parity_test.dart` |
| ✅ | Device-written legacy DB (with WAL) opens in place on Android; 25/25 tables identical | Emulator run + `test/data/legacy_device_snapshot_test.dart` |
| ✅ | AsyncStorage language and onboarding imported on Android (onboarding value is `'1'`) | same |
| ✅ | Older install missing columns and indexes is repaired | same |
| ✅ | Legacy data backfills ported (expense_items / maintenance_items from parent rows; list-based drivers → `drivers`) | `lib/data/db/legacy_boot.dart`, `test/data/db/legacy_boot_test.dart` |
| ✅ | Photo and attachment `file://` URIs resolve after update; iOS container-path rewrite | `lib/data/legacy/legacy_files.dart`, `test/data/legacy_files_test.dart`, `test/integration/legacy_attachments_test.dart`. ✅ Android photo resolves as stored. ✅ iOS simulator: stale container UUID resolved. ✅ A stored attachments JSON with a stale path shows the moved files in Log view; display, export and vehicle photos all go through `LegacyFiles.resolve`. Deliberate change: `removePhoto` resolves the same way, so deleting or replacing a vehicle photo under a stale iOS path removes the file (legacy left it behind) |
| ✅ | Backup v1 restores in Flutter; a Flutter backup restores in RN | Legacy fixtures restore in Flutter (`legacy_files_test.dart`); Flutter fixtures, plain and encrypted, restore in legacy (`legacy-rn/test/migration-export/flutter-backup-import.test.ts`) |
| ✅ | Notification schedules rebuilt on first launch | The update drops expo's alarms. Date reminders are rebuilt on the first Garage load; refueling states whose reminder was still pending are forgotten once (`forgetUndeliveredLegacySchedules`, flag `migration.refueling_schedules_rebuilt`) so they are scheduled again, while delivered ones stay acknowledged |
| ⬜ | Pro entitlement survives update | RevenueCat sandbox |
| ⬜ | UMP consent survives update | UMP debug geography |
| 🟨 | Placed widgets survive update | Same provider class names and `mymovo_widget_prefs`. ✅ A placed widget kept its car across a debug → release update of the Flutter app. ⬜ Over the RN build |
| ✅ | Snapshot of `vehico.db` taken before the first Flutter migration step | `lib/data/db/db_snapshot.dart`, `openWithSnapshot` in `lib/data/db/open_database.dart`, `test/data/db/db_snapshot_test.dart`. When the file holds data and its user_version is below the latest (RN leaves 0), `vehico.db` and its WAL are copied to `vehico.db.pre-v<N>`. A throwing step puts the copy back and raises `DatabaseMigrationException` (startup error screen, no crash loop on a half-migrated file); the copy is deleted after 3 clean launches. Fresh installs take none |
| ⬜ | Upgrade matrix: Flutter build over RN 1.0.16 (code 23) and over the previous release, with real-size data | Phase 7 |

## 13. Legacy gaps and decisions

| Status | Item | Decision / notes |
|---|---|---|
| ⬜ | iOS has never shipped (simulator: builds, runs, legacy paths and RTL verified, see PHASE0_RESULTS.md) | Decide: first iOS release as a new app (no data continuity needed) |
| ⬜ | `flutter test` on a device uninstalls the app afterwards | Never run integration tests on a phone whose data matters (see test header) |
| ⬜ | 103 translation gaps (ar 38, es 27, ru 38) that already exist in the legacy app | `tool/i18n_report.md`. English shows, as in legacy. Translate before release |
| ⬜ | Known data quirks in `docs/DATA_FUNCTIONS.md` (e.g. `deleteDriver` leaves `incomes.driver_id`) | Default: preserve during migration, fix after (plan §5 Phase 2) |
| ⬜ | Role checks only in the UI (`docs/SCREENS.md`) | Enforce in repositories as well (plan §3) |
| ⬜ | PINs stored in plain text in `users.pin` | Decide: hash on first Flutter launch (must stay readable by a rollback build) or keep until rollout completes |
| ➖ | Stray legacy files: `*.backup`, `*.backup2`, `*.tsx.new`, `reading-form.backup.tsx`, `reading-form-*.tsx` | Not ported |

