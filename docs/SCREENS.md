# MyMovo Screen Reference

## Scope and conventions

This document describes the current working tree as of 2026-09-24. It is a source-level reference for the Expo Router application in `src/app`, not a design specification.

- The app entry point is `expo-router/entry` in `package.json`.
- The application uses Expo SDK 57, React Native 0.86, TypeScript, NativeWind, Expo SQLite, and file-based routing.
- There are **32 production, user-facing screen modules** under `src/app` and four layout-only modules. Layouts are documented separately and are not included in the screen count.
- The `(tabs)` directory is a route group. It does not appear in a URL.
- A route such as `/vehicle/42` maps to `src/app/vehicle/[id].tsx`; `id=42` is a dynamic path parameter.
- Query parameters are also read through Expo Router's local search-parameter API. Values arrive as strings and are usually converted with `Number(...)` or `String(...)` in the screen.
- “Destination” lists explicit navigation performed by that screen. The shared tab bar and add-record sheet also create navigation entry points described in the architecture section.
- Unless stated otherwise, database failures are not caught by a screen-level error state. Most asynchronous forms rely on disabled saving controls, while list screens generally expose loading and empty states but no retry UI.

## Architecture

### Application shell

`src/app/_layout.tsx` is the application bootstrap and root stack:

1. Loads the bundled Archivo and IBM Plex Mono fonts.
2. Initializes i18n before rendering the application.
3. On native platforms, dynamically configures local notification permissions and the Android reminders channel.
4. Mounts a `GestureHandlerRootView`.
5. Opens the local SQLite database `vehico.db` through `SQLiteProvider` and runs `initializeDatabase` on startup.
6. Mounts `SettingsProvider`, then `SessionProvider`, then the root `AppGate`.
7. Hides the root navigation until fonts and i18n are ready.
8. Redirects to `/lock` whenever the local lock is enabled and no local user is signed in.

The root stack has no native headers. It registers the `(tabs)` branch and all root-level screens. Nine routes explicitly use native modal presentation with the `slide_from_bottom` animation.

### Presentation and localization

- `src/global.css` and NativeWind define the utility layer and dark palette variables.
- `src/lib/theme.ts` resolves the saved `auto`, `light`, or `dark` preference against the device color scheme.
- Screens obtain colors through `useAppTheme()` and persisted display settings through `useSettingsSnapshot()` or `useAppSettings()`.
- UI text is bundled offline for English, Arabic, and Russian under `src/locales`.
- Arabic applies right-to-left direction through React Native's `I18nManager`; directional chevrons are flipped in components that expose `isRTL`.
- Language is persisted in AsyncStorage under `app_language` and mirrored to the legacy SQLite `language` setting. A native relayout may be required when entering or leaving RTL mode.
- Number, money, and date formatting use the active locale and settings. Odometer values remain in the unit stored on each vehicle.

### Local data architecture

There is no remote API, cloud database, or remote authentication client in `src`. Production records are stored locally.

| Layer                   | Source of truth                                                                            | Notes                                                                                                                                                       |
| ----------------------- | ------------------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Vehicles                | `vehicles`                                                                                 | Identity, type, fuel, photo, per-vehicle meter unit, current meter, assigned driver.                                                                        |
| Fuel and charging       | `fuel_logs`                                                                                | Fill-ups and electric sessions share one table; charging-specific columns are nullable.                                                                     |
| Expenses                | `expenses`, `expense_items`                                                                | One expense may contain several category line amounts.                                                                                                      |
| Maintenance             | `maintenance_records`, `maintenance_items`                                                 | One service may contain several service-type line amounts.                                                                                                  |
| Meter readings          | `readings`                                                                                 | Explicit odometer or hour-meter entries.                                                                                                                    |
| Checklists              | `checklist_templates`, `checklist_template_items`, `checklist_runs`, `checklist_run_items` | Templates are reusable; each run owns a copy of its item labels and checked state.                                                                          |
| Reminders               | `reminders`                                                                                | Date- or meter-based, optionally recurring maintenance/expense reminders.                                                                                   |
| Fleet work              | `routes`                                                                                   | Trips and freight records, including income, reimbursement, cargo, and attachments.                                                                         |
| Income                  | `incomes`                                                                                  | Payments, optionally linked to a route and driver.                                                                                                          |
| People                  | `drivers`                                                                                  | Driver profiles, license data, activity, and assignments.                                                                                                   |
| App users               | `users`                                                                                    | Local role and optional PIN. This is separate from operational driver profiles.                                                                             |
| Reusable values         | `data_lists`                                                                               | Seeded and user-maintained categories, places, payment methods, networks, and related values. Driver values are migrated to the `drivers` table at startup. |
| Preferences and session | `app_settings`                                                                             | Theme-adjacent settings, selected vehicle, list seed version, lock flag, and selected local user ID.                                                        |
| Images                  | App document directory                                                                     | Native photos are copied into `vehicle-photos` or `attachments`; web uses data URLs or the original URI.                                                    |

SQLite runs in WAL mode with foreign keys enabled. Startup creates missing tables and indexes, adds missing columns, backfills expense/service item tables, seeds standard lists, migrates legacy list-based drivers, creates a default `Owner` user when no users exist, and seeds four checklist templates on an empty checklist database.

### State ownership and refresh behavior

- `SettingsProvider` owns the persisted `AppSettings` object and the resolved theme. Formatting helpers read a synchronized settings snapshot.
- `SessionProvider` owns the local lock flag, selected local user, role, and permission checks.
- Screen records are local React state loaded from SQLite, usually with `useFocusEffect` so returning to a screen refreshes its data.
- Most vehicle-aware screens resolve a vehicle in this order: explicit `vehicleId`, saved `lastVehicleId`, first vehicle, then `getPrimaryVehicle` where the form calls it. `getPrimaryVehicle` creates a placeholder vehicle if the database has none.
- Fuel, expense, service, and reading persistence calls synchronize the vehicle's stored meter to the greatest known value. The same synchronization runs after deletion.
- Local notifications are configured in the native bootstrap. Garage and Reminders refresh immediate due notifications and future date schedules when focused.

### Local roles and access model

`src/db/users.ts` defines a local, device-only role model. When no local user is selected, `can(null, action)` returns `true`, so the default unlocked state has full capabilities.

| Role    | View | Create | Edit | Delete | Manage users | Manage settings |
| ------- | ---: | -----: | ---: | -----: | -----------: | --------------: |
| Owner   |  Yes |    Yes |  Yes |    Yes |          Yes |             Yes |
| Manager |  Yes |    Yes |  Yes |    Yes |           No |              No |
| Driver  |  Yes |    Yes |  Yes |     No |           No |              No |
| Viewer  |  Yes |     No |   No |     No |           No |              No |

Permission checks are applied in a limited set of UI locations:

- The central add-record sheet disables all eight create choices for a viewer.
- `SwipeableRow` suppresses its swipe-delete affordance when the selected role cannot delete.
- More hides Users when `manageUsers` is unavailable.
- More hides Export when `manageSettings` is unavailable; the visible Export action is still only a “not available” alert.
- `/users` renders a no-access message unless `manageUsers` is allowed.

The role checks are not a complete route guard or database authorization layer. Most individual form routes, timeline delete actions, vehicle delete buttons, template deletion controls, and other mutations do not independently call `can(...)`. A viewer or driver can therefore still reach some mutating screens through direct navigation or controls outside the shared permission checks.

### Local lock, not remote authentication

The security boundary is a local application lock, not remote authentication:

- `/users` stores `app_lock_enabled` and the selected user ID in the local `app_settings` table.
- `/lock` lists active local users. A profile with a PIN requires an exact PIN match; a profile without a PIN can be selected and unlocked directly.
- PINs are stored as plain text in the local `users.pin` column. There is no SecureStore, biometric prompt, password hashing, server verification, token, or account recovery flow in the current source.
- The default seeded `Owner` has no PIN.
- Enabling the lock clears the in-memory user. `AppGate` then replaces every non-lock route with `/lock`.
- Successful sign-in stores the selected local user ID and restores that role for the running session.
- Signing out deletes the selected user ID and returns to the lock screen.
- When lock is disabled, the app opens without a mandatory profile selection.

## Navigation map

### Navigator hierarchy

```text
App bootstrap
└── Root stack
    ├── /lock                         automatic gate when local lock is active
    ├── /onboarding                   first-run flow; shown while onboarding is incomplete and the garage is empty
    │   ├── /onboarding/welcome
    │   ├── /onboarding/language
    │   ├── /onboarding/features/fuel
    │   ├── /onboarding/features/expenses
    │   ├── /onboarding/features/maintenance
    │   ├── /onboarding/features/checklists
    │   ├── /onboarding/features/reports
    │   ├── /onboarding/features/fleet
    │   └── /onboarding/vehicle
    └── (tabs)
        ├── /                         Garage; custom tab destination
        ├── /reports                  Reports; custom tab destination
        ├── /settings                 More/Settings; custom tab destination
        ├── /maintenance              hidden tab parent
        │   ├── /maintenance          maintenance history
        │   ├── /maintenance/reminders custom tab destination
        │   └── /maintenance/drivers  driver administration
        └── /logs                     hidden tab parent
            ├── /logs                 fuel logs
            └── /logs/expenses        expense logs
    ├── /vehicle-form                 modal
    ├── /vehicle/[id]                 dynamic stack screen
    ├── /history
    ├── /cars
    ├── /app-settings
    ├── /manage-data
    ├── /about
    ├── /privacy
    ├── /list-editor
    ├── /users
    ├── /fleet
    ├── /fleet-report
    ├── /incomes
    ├── /expense-report
    ├── /log                         legacy, unlinked quick-entry stack screen
    ├── /log-view
    ├── /fuel-log-form               modal
    ├── /expense-form                modal
    ├── /maintenance-form            modal
    ├── /reminder-form               modal
    ├── /route-form                  modal
    ├── /reading-form                modal
    ├── /income-form                 modal
    └── /checklist-form              modal
```

### Custom tab bar

`src/components/tab-bar.tsx` replaces the native tab bar. It presents five controls from left to right:

1. Garage: `/`
2. Reports: `/reports`
3. Center add button: opens the shared add-record sheet
4. Reminders: `/maintenance/reminders`
5. Settings: `/settings`

The active match is exact for `/`, prefix-based for `/reports`, `/maintenance`, and `/settings`. The `(tabs)/_layout.tsx` metadata labels `/settings` as “More,” but the custom bar labels it “Settings.”

The add-record sheet opens these routes without parameters:

- `/fuel-log-form`
- `/expense-form`
- `/maintenance-form`
- `/reminder-form`
- `/reading-form`
- `/route-form`
- `/checklist-form`
- `/income-form`

Vehicle creation is not in this sheet; it is available from Garage, Cars, and vehicle-selection sheets.

### Hidden tab routes

Two immediate tab children are explicitly hidden with `href: null` in `(tabs)/_layout.tsx`:

- `/logs`, together with its nested `/logs/expenses`
- `/maintenance`, together with `/maintenance/reminders` and `/maintenance/drivers`

They remain valid navigable routes. `/maintenance/reminders` is promoted into the custom bar; the others are reached through settings, internal segment changes, banners, or linked actions.

### Native modal routes

The root stack explicitly uses `presentation: 'modal'` and `slide_from_bottom` animation for:

- `/vehicle-form`
- `/fuel-log-form`
- `/expense-form`
- `/maintenance-form`
- `/reminder-form`
- `/route-form`
- `/reading-form`
- `/income-form`
- `/checklist-form`

Other screens that visually contain a React Native `Modal`—for example driver, user, list, picker, and settings editors—are stack screens with in-page modal overlays, not Expo Router modal routes.

### Legacy route

`/log` is a registered root-stack route but has no inbound link in the current source. It is the legacy combined Fuel/Expense quick-entry screen. The central add sheet and all visible record lists now use the dedicated form routes. `/log` remains callable by URL and internally replaces electric vehicles with `/fuel-log-form`.

## Route parameter reference

| Screen route        | Parameter     | Kind and meaning                                    | Current handling                                                                                                           |
| ------------------- | ------------- | --------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| `/vehicle/[id]`     | `id`          | Required dynamic path segment; vehicle database ID. | Converted to `Number`; the vehicle is loaded on every focus.                                                               |
| `/vehicle-form`     | `id?`         | Query; edit an existing vehicle.                    | Truthy string is converted to a number; absent means create.                                                               |
| `/fuel-log-form`    | `id?`         | Query; edit a fuel/charging record.                 | Loads the record and its vehicle; absent means create.                                                                     |
| `/fuel-log-form`    | `vehicleId?`  | Query; preselect a vehicle for a new record.        | Falls back to last vehicle, then primary vehicle.                                                                          |
| `/expense-form`     | `id?`         | Query; edit an expense.                             | Loads the record; absent means create.                                                                                     |
| `/expense-form`     | `vehicleId?`  | Query; preselect a vehicle.                         | Falls back to last, first, then primary vehicle.                                                                           |
| `/expense-form`     | `reminderId?` | Query; create from an expense reminder.             | New records prefill title/category/meter/notes and complete the reminder after creation.                                   |
| `/maintenance-form` | `id?`         | Query; edit a service record.                       | Loads the record; absent means create.                                                                                     |
| `/maintenance-form` | `vehicleId?`  | Query; preselect a vehicle.                         | Read during the mount load; absent falls back to last, first, then primary vehicle.                                        |
| `/maintenance-form` | `reminderId?` | Query; create from a maintenance reminder.          | New records prefill title/category/meter/notes and complete the reminder after creation.                                   |
| `/reminder-form`    | `id?`         | Query; edit a reminder.                             | Loads the reminder and then reloads the category list for its kind.                                                        |
| `/reminder-form`    | `vehicleId?`  | Query; preselect a vehicle.                         | Falls back to last, first, then primary vehicle.                                                                           |
| `/route-form`       | `id?`         | Query; edit a route.                                | Loads the route. No current in-app destination supplies this edit ID.                                                      |
| `/route-form`       | `vehicleId?`  | Query; preselect a vehicle.                         | Falls back to last, first, then primary vehicle.                                                                           |
| `/reading-form`     | `id?`         | Query; edit a meter reading.                        | Loads the reading. No current in-app destination supplies this edit ID.                                                    |
| `/reading-form`     | `vehicleId?`  | Query; preselect a vehicle.                         | Falls back to last, first, then primary vehicle.                                                                           |
| `/income-form`      | `id?`         | Query; edit income.                                 | Loads the income record; absent means create.                                                                              |
| `/income-form`      | `vehicleId?`  | Query; preselect a vehicle.                         | Falls back to last, then primary vehicle.                                                                                  |
| `/checklist-form`   | `vehicleId?`  | Query; preselect a vehicle.                         | Falls back to last, first, then primary vehicle.                                                                           |
| `/checklist-form`   | `templateId?` | Query; preselect a template if it exists.           | Invalid or missing IDs fall back to the first template.                                                                    |
| `/log-view`         | `kind?`       | Query; record discriminator.                        | Expected values are `fuel`, `expense`, `service`, and `checklist`. The final branch loads a checklist for any other value. |
| `/log-view`         | `id?`         | Query; record database ID.                          | Converted to a finite number; missing or invalid values show “Record not found.”                                           |
| `/log`              | `segment?`    | Legacy query; initial combined-form segment.        | Only `expense` selects expenses; every other or absent value selects fuel.                                                 |
| `/log`              | `vehicleId?`  | Legacy query; locks the form to a vehicle.          | A valid supplied ID fixes the displayed vehicle and hides the selector; otherwise normal fallback selection is used.       |
| `/list-editor`      | `category?`   | Query; one of the 12 reusable-list categories.      | Defaults to `fuel_type`; the value is cast to `ListCategory`.                                                              |
| `/list-editor`      | `title?`      | Query; optional screen-title override.              | Used verbatim; current list-editor callers do not supply it.                                                               |
| `/expense-report`   | `category?`   | Query; primary or line-item category to report.     | Missing category becomes an empty string and normally produces an empty report.                                            |
| `/incomes`          | `vehicleId?`  | Query; preferred initial vehicle.                   | Valid requested ID wins, then last vehicle, then first vehicle.                                                            |

All other listed screens currently read no route parameters.

## Compact route index

|   # | Route                    | Source path                                | Surface                                          |
| --: | ------------------------ | ------------------------------------------ | ------------------------------------------------ |
|   1 | `/`                      | `src/app/(tabs)/index.tsx`                 | Garage; custom tab                               |
|   2 | `/reports`               | `src/app/(tabs)/reports.tsx`               | Reports; custom tab                              |
|   3 | `/settings`              | `src/app/(tabs)/settings.tsx`              | More/Settings; custom tab                        |
|   4 | `/maintenance`           | `src/app/(tabs)/maintenance/index.tsx`     | Hidden tab parent; stack child                   |
|   5 | `/maintenance/reminders` | `src/app/(tabs)/maintenance/reminders.tsx` | Reminders; custom-tab target under hidden parent |
|   6 | `/maintenance/drivers`   | `src/app/(tabs)/maintenance/drivers.tsx`   | Hidden tab child; stack screen                   |
|   7 | `/logs`                  | `src/app/(tabs)/logs/index.tsx`            | Hidden tab parent; fuel list                     |
|   8 | `/logs/expenses`         | `src/app/(tabs)/logs/expenses.tsx`         | Hidden tab child; expense list                   |
|   9 | `/vehicle-form`          | `src/app/vehicle-form.tsx`                 | Root modal                                       |
|  10 | `/vehicle/[id]`          | `src/app/vehicle/[id].tsx`                 | Dynamic root-stack screen                        |
|  11 | `/cars`                  | `src/app/cars.tsx`                         | Root-stack screen                                |
|  12 | `/history`               | `src/app/history.tsx`                      | Root-stack screen                                |
|  13 | `/fuel-log-form`         | `src/app/fuel-log-form.tsx`                | Root modal                                       |
|  14 | `/expense-form`          | `src/app/expense-form.tsx`                 | Root modal                                       |
|  15 | `/maintenance-form`      | `src/app/maintenance-form.tsx`             | Root modal                                       |
|  16 | `/reminder-form`         | `src/app/reminder-form.tsx`                | Root modal                                       |
|  17 | `/route-form`            | `src/app/route-form.tsx`                   | Root modal                                       |
|  18 | `/reading-form`          | `src/app/reading-form.tsx`                 | Root modal                                       |
|  19 | `/income-form`           | `src/app/income-form.tsx`                  | Root modal                                       |
|  20 | `/checklist-form`        | `src/app/checklist-form.tsx`               | Root modal                                       |
|  21 | `/checklists`            | `src/app/checklists.tsx`                   | Root-stack screen                                |
|  22 | `/log-view`              | `src/app/log-view.tsx`                     | Root-stack detail screen                         |
|  23 | `/log`                   | `src/app/log.tsx`                          | Legacy, unlinked root-stack screen               |
|  24 | `/incomes`               | `src/app/incomes.tsx`                      | Root-stack screen                                |
|  25 | `/fleet`                 | `src/app/fleet.tsx`                        | Root-stack screen                                |
|  26 | `/fleet-report`          | `src/app/fleet-report.tsx`                 | Root-stack report                                |
|  27 | `/expense-report`        | `src/app/expense-report.tsx`               | Root-stack report                                |
|  28 | `/list-editor`           | `src/app/list-editor.tsx`                  | Root-stack list manager                          |
|  29 | `/manage-data`           | `src/app/manage-data.tsx`                  | Root-stack data manager                          |
|  30 | `/users`                 | `src/app/users.tsx`                        | Root-stack local user/role manager               |
|  31 | `/app-settings`          | `src/app/app-settings.tsx`                 | Root-stack preferences screen                    |
|  32 | `/lock`                  | `src/app/lock.tsx`                         | Local lock gate                                  |
|  33 | `/about`                 | `src/app/about.tsx`                        | Root-stack app and privacy overview              |
|  34 | `/privacy`               | `src/app/privacy.tsx`                      | Root-stack privacy policy                        |

## Screen reference

### 1. Garage

**Route and source:** `/` from `src/app/(tabs)/index.tsx`.

**Purpose:** Main dashboard and launch point for the currently selected vehicle.

**Visible UI and actions:**

- Header with search toggle, “Garage,” income shortcut, and vehicle dropdown.
- Optional shared search panel with free text, All/Fuel/Expense/Service chips, and all-time, current/previous month, 3/6-month, previous/current-year, or custom date range.
- Horizontal reminder area. It can show a projected next refueling, up to six active reminders, and a “Log hours” card for hour-meter vehicles or equipment types.
- Odometer/hour-meter summary card.
- Spend, fuel-efficiency, and next-service summary cards.
- Pending checklist section: up to three pending runs, or a “Start a checklist” card.
- Recent activity timeline: the six newest completed records when not searching, or up to 30 matching records.
- Record timeline rows expand to show details and View, Edit, and Delete actions.
- When there are no vehicles, a full empty state and Add car button appear.

**Inputs and actions:**

- Select a vehicle; the ID is saved as `lastVehicleId`.
- Open Income, Add Vehicle, Reminders, Reading, Fuel, Reminder, Checklist, Vehicle Detail, or History.
- Tap a reminder to open the corresponding expense or maintenance form with `vehicleId` and `reminderId`.
- Delete a reminder after confirmation.
- Mark an overdue reminder done directly with `completeReminder`, supplying the current vehicle meter.
- View a timeline record through `/log-view`; edit fuel, expense, or service through its form. Checklist editing goes to `/checklists` because a specific run is not passed.
- Delete a timeline record after confirmation.

**State and data:** Loads all vehicles plus the selected vehicle's fuel logs, expenses, active reminders, maintenance records, and checklist runs. It computes next refueling from at least two fuel logs, next service from active reminders, month spend, fill-up efficiency, filtered spend, and pending/completed checklist counts. Native reminder notifications are refreshed on focus.

**Validation and states:** Search is case-insensitive and requires every whitespace-separated word to match. Invalid or incomplete custom dates are treated as no range rather than producing a form error. No explicit loading state exists; the initial empty-vehicle view can appear before the first asynchronous load. Database errors have no screen-level state. Both filtered and unfiltered no-record states are explicit.

**Navigation destinations:** `/vehicle-form`, `/incomes?vehicleId=...`, `/maintenance/reminders`, `/reading-form?vehicleId=...`, `/fuel-log-form?vehicleId=...`, `/expense-form` or `/maintenance-form` with reminder parameters, `/vehicle/[id]`, `/checklists`, `/checklist-form`, `/history`, and record edit/detail forms.

**Access:** No screen-specific role gate. Timeline delete buttons are not wrapped in the shared `SwipeableRow` permission check.

### 2. Reports

**Route and source:** `/reports` from `src/app/(tabs)/reports.tsx`.

**Purpose:** The Reports Center. One dataset is loaded per filter selection and every report category derives from it, so switching categories is instant and two categories can never disagree about the same period.

**Visible UI and actions:**

- Vehicle scope header: the selected vehicle (or "All vehicles") with make, model and odometer, a share button, and a sheet that switches the scope.
- Category strip: eight categories — General, Refuelling, Expenses, Income, Service, Routes, Readings, and Maintenance. The labels are translated, so the strip is wider than any phone: it slides horizontally and every category is reachable by sliding it. A brand-coloured segment of the rule under the strip marks the active category; it slides to the next category and follows the strip as it is scrolled.
- Period selector: a single card showing the current period and the number of entries it contains, opening the same presets and custom range in a sheet.
- General shows a two-column summary of the headline figures; every other category shows its figures as a swipeable card carousel.
- Charts per category: bar, line and donut, built from the same report data.
- The report sections fade and rise in when the category changes.

**Inputs and actions:** Switch the vehicle scope, slide or tap a category, change the period, and share the current report as plain text. There are no record-edit or detail links on this screen.

**State and data:** The active category and the vehicle scope live in the URL (`/reports?tab=…&vehicle=…`), so a copied link restores the exact view. All arithmetic lives in `src/reports/*` as pure, unit-tested functions; the screen owns only filter state, presentation and the share text.

**Validation and states:** A category with no rows shows an explicit empty state rather than a zero. Period changes reload the dataset; changing the category does not.

**Navigation destinations:** No explicit route push. The vehicle sheet can open `/vehicle-form` from the shared dropdown's Add car action.

**Access:** No screen-specific role gate.

### 3. More / Settings hub

**Route and source:** `/settings` from `src/app/(tabs)/settings.tsx`.

**Purpose:** Hub for preferences, fleet administration, local users, lists, checklists, and app information.

**Visible UI and actions:**

- General section: Application settings and, when present, current local user's name and role.
- Vehicle section: Fleet, Drivers, Manage cars, Service history, and Reminder settings.
- Manage section: Users and roles when allowed, Manage data, and Checklists.
- Data section: Export data when `manageSettings` is allowed. Pressing it only shows a “not available” alert.
- About section: About MyMovo opens `/about`; Privacy policy opens `/privacy`.

**Inputs and actions:** Tap any visible row to navigate. No forms are edited on this screen.

**State and data:** Reads the current local user and permission checks from `SessionContext`; all other content is static translated configuration.

**Validation and states:** No loading, validation, empty, or error state. The current-user row is absent when no local user is selected. The Data section can be visually empty for roles without `manageSettings`.

**Navigation destinations:** `/app-settings`, `/language`, `/fleet`, `/maintenance/drivers`, `/cars`, `/maintenance`, `/maintenance/reminders`, `/users`, `/manage-data`, `/checklists`, `/about`, and `/privacy`.

**Access:** Users is rendered only with `manageUsers`; Export is rendered only with `manageSettings`. With no selected user, the permission helper grants both.

### 4. Maintenance records

**Route and source:** `/maintenance` from `src/app/(tabs)/maintenance/index.tsx`.

**Purpose:** Vehicle-specific service history.

**Visible UI and actions:**

- Maintenance title, Drivers shortcut, and vehicle dropdown.
- Service cards showing service names, date, optional description, total cost, maintenance kind, and optional meter.
- Swipe-to-delete on cards.
- Floating add button.

**Inputs and actions:** Select a vehicle, open a service for editing, delete it by swipe, open Drivers, or create a new service.

**State and data:** Loads all vehicles, restores the selected vehicle, fetches the selected vehicle record, and loads its maintenance records on focus. Selection is persisted as `lastVehicleId`.

**Validation and states:** A spinner is shown during initial vehicle loading. If records are empty, the message distinguishes “no maintenance” from “add a vehicle first.” There is no caught error or retry state.

**Navigation destinations:** `/maintenance-form?id=...` for edit, `/maintenance-form` for create, and `/maintenance/drivers`.

**Access:** No route-level role check. Swipe deletion is hidden for roles without delete permission, but this screen has no alternative delete control.

### 5. Reminders

**Route and source:** `/maintenance/reminders` from `src/app/(tabs)/maintenance/reminders.tsx`.

**Purpose:** Manage active date- and meter-based maintenance or expense reminders. It is the destination represented by the Reminders custom-tab button even though its parent tab is hidden.

**Visible UI and actions:**

- Reminders title and vehicle dropdown.
- Optional maintenance-due warning banner for meter reminders within a hard-coded 500 units; banner copy uses the saved advance-notice value.
- Reminder cards with title, notes, due date/time or meter, recurrence, urgency status, remaining distance/days, and a Mark as done button.
- Swipe-to-delete and a floating add button.

**Inputs and actions:**

- Select a vehicle or edit a reminder.
- Swipe to delete a reminder.
- Mark as done opens `/expense-form` or `/maintenance-form` with the vehicle and reminder IDs. The actual completion occurs after a new expense/service is saved.
- Tap the banner to open maintenance history.

**State and data:** Loads vehicles, the selected vehicle, and `getActiveReminders`. On native platforms it also runs immediate due-notification and future-schedule synchronization.

**Validation and states:** Initial loading uses a spinner. Empty reminders and no-vehicle states are explicit. Delete has no confirmation dialog. Notification failures are swallowed by the notification service and do not show a screen error.

**Navigation destinations:** `/reminder-form`, `/reminder-form?id=...`, `/expense-form` or `/maintenance-form` with reminder parameters, and `/maintenance`.

**Access:** No screen-level role check. Swipe deletion follows the shared delete permission.

### 6. Drivers

**Route and source:** `/maintenance/drivers` from `src/app/(tabs)/maintenance/drivers.tsx`.

**Purpose:** Manage operational driver profiles, license data, status, and assignment usage.

**Visible UI and actions:**

- Drivers title/subtitle and close button.
- Driver cards with name, inactive badge, license-expired/expiring badge, contact/license summary, expiry date, and usage count.
- Swipe deletion with confirmation.
- Floating add button.
- In-page bottom modal for add/edit with name, phone, email, license number, license class, license expiry date, notes, and Active switch.

**Inputs and actions:** Add, edit, activate/deactivate, close, or delete a driver. Deletion detaches the driver from routes, expenses, services, readings, and vehicles before deleting the profile.

**State and data:** Loads all drivers and aggregate usage counts from routes, expenses, maintenance, readings, and vehicles. License status is computed from today's date; an expiry within 30 days is “expiring.”

**Validation and states:** Name is required. A nonempty expiry must match `YYYY-MM-DD`; no semantic calendar-date check is performed beyond the regex. Email and phone are not format-validated. The Save button is disabled while saving. Initial loading uses a spinner and the list has an explicit empty state. Save/load failures have no in-screen error state.

**Navigation destinations:** `router.back()` only.

**Access:** No screen-level role gate. Swipe deletion follows delete permission.

### 7. Fuel logs

**Route and source:** `/logs` from `src/app/(tabs)/logs/index.tsx`.

**Purpose:** Hidden-tab fuel and charging list for one vehicle.

**Visible UI and actions:**

- Fuel/Expense segment control.
- Horizontal vehicle selector.
- Fuel cards with fill-up or charging summary, meter, date/time, full-tank marker, and cost.
- Swipe delete, card press to edit, and floating add button.

**Inputs and actions:** Switch to expenses, change vehicle, add a fuel/charge record, edit a card, or delete it by swipe.

**State and data:** Loads vehicles, restores `lastVehicleId`, then loads fuel logs for the selected vehicle on focus and selection changes.

**Validation and states:** An activity indicator is shown while vehicles load. The list suppresses its empty component while loading. Empty copy distinguishes no fuel logs from no vehicles. There is no confirmation or caught error state for deletion/loading.

**Navigation destinations:** `/logs/expenses` with `replace`, `/fuel-log-form?id=...` for edit, and `/fuel-log-form?vehicleId=...` for create.

**Access:** No screen-level role check. Swipe deletion follows delete permission.

### 8. Expense logs

**Route and source:** `/logs/expenses` from `src/app/(tabs)/logs/expenses.tsx`.

**Purpose:** Hidden-tab expense list for one vehicle.

**Visible UI and actions:**

- Fuel/Expense segment control, vehicle selector, expense cards, swipe delete, edit-on-press, and floating add button.
- Cards show combined category names, title or description, date/time, and amount.

**Inputs and actions:** Switch to fuel, select a vehicle, add/edit an expense, or swipe to delete.

**State and data:** Loads vehicles, restores the selected vehicle, and reloads expenses for that vehicle on focus/selection.

**Validation and states:** A spinner replaces the list during initial vehicle loading. Empty copy distinguishes no expenses from no vehicles. There is no caught error or delete confirmation state.

**Navigation destinations:** `/logs` with `replace`, `/expense-form?id=...`, and `/expense-form?vehicleId=...`.

**Access:** No screen-level role check. Swipe deletion follows delete permission.

### 9. Add / edit vehicle

**Route and source:** `/vehicle-form` from `src/app/vehicle-form.tsx`. This is a native root modal.

**Purpose:** Create or edit a vehicle/equipment profile.

**Visible UI and actions:**

- Add Vehicle or Edit Vehicle title.
- Vehicle photo preview with Library and Camera actions.
- Name, make, model, year, and plate fields.
- Odometer/hour-meter value and per-vehicle unit selector (`km`, `mi`, `hours`).
- Vehicle type chips: Car, Motorcycle, Bus, Truck, Airplane, Boat, Tractor, Generator, Other.
- Fuel type chips and a Plug-in hybrid checkbox when a hybrid fuel is selected.
- Assigned driver picker with inline list creation.
- Cancel and Add/Save buttons.

**Inputs and actions:** Select or capture a photo; edit all profile fields; select type, unit, fuel, hybrid status, and driver; save or cancel.

**State and data:** Create mode initializes the meter unit from global settings. Edit mode loads the vehicle, its current stored meter, and `hasLogRecords`. Photos are copied to local storage on native. Save calls `createVehicle` or `updateVehicle` and then goes back.

**Validation and states:** Make and model are required. Optional year must be four digits and 1900–2100. A supplied meter must be finite and nonnegative. If any fuel, expense, service, or reading record exists, edit mode disables the meter and retains the original value. Photo permission and save failures use alerts. There is no screen-level initial loading or database error state; a missing edit record is not surfaced.

**Navigation destinations:** `router.back()` after save or cancel.

**Access:** No screen-specific role check.

### 10. Vehicle details

**Route and source:** `/vehicle/[id]` from `src/app/vehicle/[id].tsx`.

**Purpose:** Read-only profile summary with edit, meter-entry, and delete actions.

**Visible UI and actions:** Close button, vehicle name, photo or placeholder, make, model, year, plate, fuel type, assigned driver, and formatted meter. Hour-meter vehicles also get a Log hours action. Edit and Delete buttons are always present.

**Inputs and actions:** Close, edit, log a new meter reading, or delete after confirmation.

**State and data:** Fetches the vehicle and assigned driver on every focus. Deletion removes the vehicle, cascades related records through foreign keys, deletes the local vehicle photo, and goes back.

**Validation and states:** There is no separate invalid-ID state. A missing or invalid vehicle leaves the generic “Loading…” view visible indefinitely. Delete uses a confirmation alert. Query failures have no caught error state.

**Navigation destinations:** `/vehicle-form?id=...`, `/reading-form?vehicleId=...`, and `router.back()`.

**Access:** Delete is not permission-gated in this component.

### 11. Cars

**Route and source:** `/cars` from `src/app/cars.tsx`.

**Purpose:** Manage all vehicles outside the dashboard.

**Visible UI and actions:** Close button, vehicle cards with photo, display name, make/model/year, meter and plate, an always-visible remove button, and an Add car button.

**Inputs and actions:** Tap a card to edit, remove a vehicle after confirmation, add a vehicle, or close.

**State and data:** Loads all vehicles on focus. Removal deletes the database row and local photo, then reloads.

**Validation and states:** No explicit loading indicator; the empty state is visible until the first load resolves. Empty copy prompts adding a car. Database failures have no screen-level state.

**Navigation destinations:** `/vehicle-form`, `/vehicle-form?id=...`, and `router.back()`.

**Access:** No screen-specific role check; the remove button is always visible.

### 12. History

**Route and source:** `/history` from `src/app/history.tsx`.

**Purpose:** Combined chronological history for fuel, expenses, services, and completed checklists.

**Visible UI and actions:** Close button, vehicle dropdown, and expandable record timeline with View, Edit, and Delete actions.

**Inputs and actions:** Select a vehicle, expand a row, view detail, edit a record, delete after confirmation, or close. Checklist edit goes to the Checklist management screen rather than a specific run.

**State and data:** Loads vehicles and all fuel, expense, maintenance, and checklist records for the selected vehicle. Only checklist runs whose items are all checked appear.

**Validation and states:** No explicit loading state; no vehicles produces a full empty state, and no completed records produces a record-empty state. Deletes are confirmed and reloaded. Query errors have no caught state.

**Navigation destinations:** `/log-view?kind=...&id=...`, the fuel/expense/service edit modals, `/checklists`, and `router.back()`.

**Access:** No screen-specific role gate. Timeline delete actions are not protected by `SwipeableRow`.

### 13. Add / edit fuel or charging log

**Route and source:** `/fuel-log-form` from `src/app/fuel-log-form.tsx`. This is a native root modal.

**Purpose:** Create or edit fuel fill-ups and electric charging sessions.

**Visible UI and actions:**

- Add/Edit Fuel Log title and close button.
- Date and time.
- Odometer/hour-meter input with latest-reading hint.
- For plug-in hybrids, Fuel fill-up versus Electric charge mode; non-plug-in hybrids get fuel-type chips.
- Fuel mode: amount, price per unit, calculated/entered total cost, station, and Full tank switch.
- Charge mode: charging type, Home/Public location, kWh, kW, duration, session timer with Start/Stop/Reset, efficiency preview, cost per kWh, charging station, charging network, and battery capacity.
- Save button.

**Inputs and actions:** Enter all common and mode-specific values; start/stop/reset the in-form timer; select managed place/network values; save or close.

**State and data:** Resolves the requested/last/primary vehicle, loads latest fuel and meter context, managed lists, and an edit record. Fuel amount, price, and cost synchronize according to the last edited field. Any two of kWh, kW, and minutes derive the third. Cost can derive from kWh times cost/kWh. Electric vehicles always use charge mode.

**Validation and states:**

- Vehicle is required.
- Date must match `YYYY-MM-DD`; new records cannot predate the latest fuel record.
- Optional time must be a valid 24-hour `HH:MM` value.
- Meter is required and numeric; new records must exceed the latest known meter when one exists.
- Edit mode rejects a duplicate date/time and requires the meter to fit between the actual previous and next neighboring records.
- Fuel mode requires positive amount and price; the active synchronization rule derives the remaining amount or cost before save.
- Charge mode requires positive total cost and kWh. Optional kW, minutes, cost/kWh, and battery capacity must be positive.
- Save is disabled while saving. There is no initial loading indicator or caught save error state.

**Navigation destinations:** `router.back()` after save or close.

**Access:** No screen-specific role check; the central sheet is the only create-permission gate.

### 14. Add / edit expense

**Route and source:** `/expense-form` from `src/app/expense-form.tsx`. This is a native root modal.

**Purpose:** Create or edit an expense with one or more category amounts and optional supporting metadata.

**Visible UI and actions:**

- Add/Edit Expense title and close button.
- Vehicle summary, title, date/time, and optional meter.
- Multi-select expense types with inline creation and “Other.”
- One amount field per selected type.
- Discount and calculated total.
- Place, driver, and payment method pickers.
- Notes and photo attachments.
- Save button.

**Inputs and actions:** Select/remove/add expense types, enter per-type costs and discount, select place/driver/payment, add/remove photos, add notes, save, or close.

**State and data:** Resolves vehicle, latest meter, payment list, optional edit record, or reminder prefill. Save normalizes categories, stores line items, synchronizes the vehicle meter, and completes a source reminder after a new expense is created.

**Validation and states:** Vehicle is required. Date/time must be valid. At least one category is required. Nonempty line costs must be finite and nonnegative. Discount must be finite/nonnegative and cannot exceed line total. Final total must be greater than zero. Optional meter must be finite/nonnegative. Photo permission and file errors use alerts. There is no initial loading or caught database error state.

**Navigation destinations:** `router.back()` after save or close.

**Access:** No screen-specific role check.

### 15. Add / edit maintenance service

**Route and source:** `/maintenance-form` from `src/app/maintenance-form.tsx`. This is a native root modal.

**Purpose:** Create or edit a preventive, corrective, or other service record.

**Visible UI and actions:**

- Add/Edit Service title and close button.
- Vehicle summary.
- Preventive/Corrective/Other selector.
- Title, date/time, and optional meter.
- Multi-select service types with inline creation.
- Per-service-type costs, discount, and calculated total.
- Place, driver, and payment method.
- Notes and photo attachments.
- Save button.

**Inputs and actions:** Select maintenance kind and service types, edit all visible fields, manage inline types, attach photos, save, or close.

**State and data:** Resolves vehicle, latest meter, payment list, edit record, or reminder prefill. Existing parts and labor cost values are preserved when editing even though they are not editable in this form. Save writes service line items, synchronizes the vehicle meter, and completes a source reminder after creation.

**Validation and states:** Same core constraints as Expense: required vehicle, valid date/time, at least one service type, valid nonnegative line costs and discount, positive final total, and valid optional meter. Saving is disabled while in progress. There is no initial loading or caught database error state.

**Navigation destinations:** `router.back()` after save or close.

**Access:** No screen-specific role check.

### 16. Add / edit reminder

**Route and source:** `/reminder-form` from `src/app/reminder-form.tsx`. This is a native root modal.

**Purpose:** Create or edit a maintenance/expense reminder due by meter or date, optionally recurring.

**Visible UI and actions:**

- Add/Edit Reminder title and close button.
- Vehicle summary.
- Maintenance versus Expense kind.
- Service-type or expense-category picker with inline creation.
- Meter-based or date-based due mode; date mode includes due time.
- One-time versus recurring choice.
- Recurring interval and period for dates, or meter interval for meter reminders.
- Optional repeat count and notes.
- Contextual completion hint and Save button.

**Inputs and actions:** Select kind/category, due mode and value, recurrence, period, repeat count, and notes; save or close.

**State and data:** Resolves vehicle, loads the category list for the selected kind, and loads edit data. The title is derived from the selected category; there is no free-form title input. Date recurrence is stored in days; hour-meter recurrence uses frequency type `hours`.

**Validation and states:** Vehicle and category are required. Date/time and meter formats are checked when nonempty. A recurring interval must be greater than zero. A supplied repeat count must be a positive integer. Due date and due meter are not themselves required. There is no initial loading or caught database error state.

**Navigation destinations:** `router.back()` after save or close.

**Access:** No screen-specific role check.

### 17. Add / edit route

**Route and source:** `/route-form` from `src/app/route-form.tsx`. This is a native root modal.

**Purpose:** Record a passenger trip or freight movement with locations, timing, meters, financial data, and attachments.

**Visible UI and actions:**

- Add/Edit Route title and close button.
- Vehicle summary and Trip/Freight selector.
- Origin place, start date/time/meter.
- Destination place, end date/time/meter.
- Trip mode: value per unit and calculated trip total.
- Freight mode: cargo type, contractor, unit, amount, weight, volume, freight value, and installments.
- Driver, trip income, driver reimbursement, calculated net, reason, notes, and attachments.
- Save button.

**Inputs and actions:** Enter all route fields, select managed places/cargo/unit/driver/reason, add inline list values, attach photos, save, or close. The central add sheet creates routes; no current list screen links to route edit.

**State and data:** Resolves vehicle and current meter, loads managed cargo/unit/reason lists, and optionally loads an edit record. Distance is `max(0, end meter - start meter)`. Trip total is distance times rate. Income minus reimbursement is shown as trip net.

**Validation and states:** Vehicle is required. Both dates are required-format and origin/destination are required. Start meter must be nonnegative and at least the current vehicle meter; end meter must be greater than start. End cannot precede start, with same-day time ordering checked only when both times are present. Trip rate, if supplied, must be nonnegative. Freight requires cargo type; freight value must be nonnegative when supplied; installments must be a positive integer when supplied. No screen-level loading or caught database error state is present.

**Navigation destinations:** `router.back()` after save or close.

**Access:** No screen-specific role check.

### 18. Add / edit meter reading

**Route and source:** `/reading-form` from `src/app/reading-form.tsx`. This is a native root modal.

**Purpose:** Create or edit an explicit odometer or hour-meter reading.

**Visible UI and actions:** Add/Edit Reading title, close button, vehicle summary, date/time, meter input with last-reading hint, driver picker, notes, photo attachments, and Save.

**Inputs and actions:** Enter date/time and meter, select a driver, attach/remove photos, add notes, save, or close. New readings can be opened from Garage, Vehicle Detail, and the central add sheet. The current source has no reading list that links an edit ID.

**State and data:** Resolves the requested/last/primary vehicle, gets the latest meter while excluding the current reading in edit mode, and loads the edit record if supplied. New readings are prefilled with latest + 1 when available.

**Validation and states:** Vehicle is required. Date must match the expected format; optional time must be valid. Meter must be numeric, greater than zero, and greater than the latest known reading. Attachment permission/file failures use alerts. There is no initial loading or caught database error state.

**Navigation destinations:** `router.back()` after save or close.

**Access:** No screen-specific role check.

### 19. Add / edit income

**Route and source:** `/income-form` from `src/app/income-form.tsx`. This is a native root modal.

**Purpose:** Record an incoming payment or other income, optionally linked to a route.

**Visible UI and actions:** Add/Edit Income title, close button, vehicle summary, date/time, income-source picker, description, amount, driver, optional route selector in an in-page modal, optional meter, payment method, notes, and Save.

**Inputs and actions:** Select/create a source, enter payment details, select a driver and route, enter meter/payment/notes, save, or close.

**State and data:** Resolves the requested, last, or primary vehicle; loads source/payment lists; preloads latest meter plus one for new records; and loads route choices for new records. Edit mode loads the income record and returns before fetching route choices, although the stored `routeId` is retained on save. A blank source is stored as `Other`.

**Validation and states:** Vehicle is required. Date/time must be valid. Amount must be finite and greater than zero. Optional meter must be finite/nonnegative. Source is not required despite an allocated error field. There is no initial loading or caught database error state.

**Navigation destinations:** `router.back()` after save or close.

**Access:** No screen-specific role check.

### 20. Start checklist run

**Route and source:** `/checklist-form` from `src/app/checklist-form.tsx`. This is a native root modal.

**Purpose:** Start a checklist run from a reusable template for one vehicle.

**Visible UI and actions:** New Checklist title, close button, vehicle summary, template chips with item counts, date/time, checkbox list copied from the selected template, notes, progress, and Save checklist.

**Inputs and actions:** Select a template, toggle its copied items, edit date/time/notes, save, or close.

**State and data:** Resolves vehicle and loads all checklist templates. A valid `templateId` wins; otherwise the first template is selected. Changing template replaces the unchecked draft items.

**Validation and states:** Vehicle is required. Date must be valid and optional time must be valid. A template must be selected. It is valid to save a partially checked or entirely unchecked run. There is no initial loading or caught database error state.

**Navigation destinations:** `router.back()` after save or close.

**Access:** No screen-specific role check.

### 21. Checklists

**Route and source:** `/checklists` from `src/app/checklists.tsx`.

**Purpose:** Complete pending runs and administer checklist templates/items for a vehicle.

**Visible UI and actions:**

- Close button and vehicle dropdown.
- Pending run cards with progress, expandable item toggles, notes, and swipe delete.
- Completed run section when at least one run is fully checked.
- Template cards with item counts, expansion, item removal, item creation, and template deletion confirmation.
- New-template input and floating add-run button.

**Inputs and actions:** Select vehicle; expand/toggle runs; swipe-delete runs; expand templates; add/remove template items; add/delete templates; start a run; close.

**State and data:** Loads vehicles, templates, template items, and runs on focus. Run completion is derived rather than stored: at least one item exists and every item is checked. Deleting a template removes its template items, while existing runs retain their own item copies.

**Validation and states:** Empty template/item names are ignored. Initial loading uses a spinner. Pending-empty, completed-empty, and no-vehicle states are represented. Run deletion has no confirmation. There is no caught error or retry state.

**Navigation destinations:** `/checklist-form?vehicleId=...` and `router.back()`.

**Access:** Swipe run deletion follows delete permission. Template deletion is a separate always-visible button and is not permission-gated here.

### 22. Record detail

**Route and source:** `/log-view` from `src/app/log-view.tsx`.

**Purpose:** Read-only detail view for a fuel, expense, service, or checklist timeline record.

**Visible UI and actions:**

- Custom header with record title and close. Service uses a back button and top edit button.
- Fuel/charge hero with vehicle and meter, fill-up or charging details, cost, station, full-tank state, and notes.
- Expense hero with vehicle/meter, category line costs, discount, total, title, place, driver, payment, description, notes, and attachments.
- Service hero with vehicle/meter, nature, service line costs, discount, total, description, notes, and attachments.
- Checklist hero with progress, item states, and notes.
- Bottom Edit action for non-service records; service has a header edit action.

**Inputs and actions:** Close/back or edit the loaded record. Checklist edit opens `/checklists`; other kinds open their dedicated form with `id`.

**State and data:** Loads managed places/drivers and then the selected record, vehicle, unit, and optional place/driver names according to `kind`.

**Validation and states:** Missing `kind`, a non-finite ID, or a missing selected record shows “Record not found” with a deleted-record hint. An unrecognized `kind` is processed by the checklist branch. A centered activity indicator is shown while loading. No caught query error state is present.

**Navigation destinations:** `/fuel-log-form?id=...`, `/expense-form?id=...`, `/maintenance-form?id=...`, `/checklists`, and `router.back()`.

**Access:** No screen-specific role check.

### 23. Legacy quick log

**Route and source:** `/log` from `src/app/log.tsx`. This root-stack route is **legacy and unlinked** in the current source.

**Purpose:** Older combined Fuel/Expense quick-entry screen retained for direct/legacy navigation.

**Visible UI and actions:**

- Back button and “Log” title.
- Fuel/Expense segment control.
- Fixed or selectable vehicle.
- Common date/time.
- Fuel mode: hybrid mode/fuel type, meter, amount, price, total, station, and Full tank switch.
- Expense mode: fixed or custom category, description, amount, discount, and meter.
- Calculated total card and Save log button.

**Inputs and actions:** Change segment, select a vehicle unless locked by query, enter a fuel or expense, save, or go back.

**State and data:** Loads vehicle, latest meter, and latest fuel price. Fuel amount/price/cost use the same synchronized calculation pattern as the dedicated form. Expense creates one category line. If the selected vehicle is electric, the fuel branch replaces itself with `/fuel-log-form?vehicleId=...`.

**Validation and states:** Vehicle is required. Fuel requires a valid date, a meter greater than the latest when known, positive amount and price, and rejects a provided nonpositive total; the synchronized amount/price/cost values are used for persistence. Expense requires a valid date, nonempty category, positive amount, nonnegative discount below amount, and valid optional meter. There is no initial loading or caught error state.

**Navigation destinations:** `/fuel-log-form?vehicleId=...` for electric vehicles and `router.back()` after save or Back.

**Access:** No screen-specific role check.

### 24. Income

**Route and source:** `/incomes` from `src/app/incomes.tsx`.

**Purpose:** List and manage income for one vehicle.

**Visible UI and actions:** Income title, vehicle dropdown, total-income and average-per-trip cards, income rows, swipe delete, and floating add button. Rows show description or source, source, driver, meter, date, and amount. There is no in-screen close button.

**Inputs and actions:** Select vehicle, add income, edit a row, or delete after confirmation.

**State and data:** Resolves requested/last/first vehicle, loads its incomes and all drivers, and summarizes total and trip-linked average.

**Validation and states:** Initial and vehicle-change loading use a spinner. Empty income and no-vehicle states are explicit. No caught error or retry state is present.

**Navigation destinations:** `/income-form?vehicleId=...`, `/income-form?id=...`, plus navigator back behavior.

**Access:** No screen-level role check. Swipe deletion follows delete permission.

### 25. Fleet

**Route and source:** `/fleet` from `src/app/fleet.tsx`.

**Purpose:** Current-month fleet overview across every vehicle.

**Visible UI and actions:** Fleet title/subtitle, Report button, month-net and open-reminder cards, and one card per vehicle with driver, meter, net, income, spend, cost per used unit, open-reminder badge, and last-service date. A driver rollup appears when assigned vehicles exist. There is no in-screen close button.

**Inputs and actions:** Open Fleet Report or a vehicle detail card.

**State and data:** `getFleetSummary` aggregates current-month fuel, expense, and service spend; incomes; all-time totals; record counts; pending reminders; last service; and per-used-unit economics directly from SQLite.

**Validation and states:** Initial loading uses a spinner. No vehicles produces an explicit fleet-empty state. There is no caught error state. Cost per unit is a dash when no used distance is available.

**Navigation destinations:** `/fleet-report` and `/vehicle/[id]`.

**Access:** No screen-specific role gate.

### 26. Fleet report

**Route and source:** `/fleet-report` from `src/app/fleet-report.tsx`.

**Purpose:** Cross-vehicle financial report with selectable period.

**Visible UI and actions:**

- Close button and This month/3 months/12 months/All time chips.
- Fleet spend, income, and net cards.
- Per-vehicle rows with net, driver, meter, and fuel/service/other-spend breakdown.
- Spend-by-vehicle donut for the top six spending vehicles.
- Net ranking by vehicle.
- Six-month fleet spend bar chart.

**Inputs and actions:** Select report period, close, or open a per-vehicle row.

**State and data:** Initial focus loads the current-month summary and fixed six-month totals. Range changes refetch only the summary; the six-month chart does not change with the selected range.

**Validation and states:** Initial loading uses a spinner. Range refetches have no loading indicator. No per-vehicle rows produces explanatory text; optional chart/ranking sections are omitted when empty. There is no caught error state.

**Navigation destinations:** `/vehicle/[id]` and `router.back()`.

**Access:** No screen-specific role gate.

### 27. Expense category report

**Route and source:** `/expense-report` from `src/app/expense-report.tsx`.

**Purpose:** Cross-vehicle report for one reusable expense category.

**Visible UI and actions:** Category/report title, close button, 7 days/30 days/12 months/All time selector, total count and amount, then expense rows with category summary, title, date/time, vehicle, optional payment, and amount.

**Inputs and actions:** Change period or close. Rows are read-only.

**State and data:** Loads all vehicles for name resolution and `getExpensesByCategory`, which matches either the primary expense category or any `expense_items` line.

**Validation and states:** Initial/reload loading uses a spinner. A missing or nonmatching category shows “No … expenses in this period.” There is no caught error state.

**Navigation destinations:** `router.back()`.

**Access:** No screen-specific role gate.

### 28. List editor

**Route and source:** `/list-editor` from `src/app/list-editor.tsx`.

**Purpose:** Add, rename, inspect usage of, and delete one category of reusable values.

**Visible UI and actions:** Category title, close button, rows with category icon and usage status, swipe delete, floating add, and an in-page add/rename modal. Expense-category rows instead open the category report and show “Tap to open the report.”

**Inputs and actions:** Add a value, edit a non-expense-category value, delete after confirmation, open an expense-category report, or close.

**State and data:** Loads values and usage counts for `category`. Most categories use `data_lists`; the driver category delegates to the `drivers` table. The optional `title` query overrides the translated category title.

**Validation and states:** Blank names are rejected silently and the save button is disabled. Initial loading uses a spinner; the list has an empty state. There is no saving indicator or caught error state. Expense-category rows cannot be renamed from this screen because tapping opens the report.

**Navigation destinations:** `/expense-report?category=...` for expense categories and `router.back()`.

**Access:** No screen-specific role check. Swipe deletion follows delete permission.

### 29. Manage data

**Route and source:** `/manage-data` from `src/app/manage-data.tsx`.

**Purpose:** Entry point for all reusable list categories.

**Visible UI and actions:** Close button, explanatory subtitle, and rows for fuel types, gas stations, charging networks, service types, expense categories, income sources, payment methods, places, drivers, cargo types, units, and reasons, each with saved count.

**Inputs and actions:** Open any category's list editor or close.

**State and data:** On focus, sequentially loads each category and updates counts. Counts begin at zero; no separate loading state is exposed.

**Validation and states:** No validation. Empty categories are represented by a zero count, not an overall empty screen. Query failures have no caught error state.

**Navigation destinations:** `/list-editor?category=...` and `router.back()`.

**Access:** No screen-specific role check.

### 30. Users and roles

**Route and source:** `/users` from `src/app/users.tsx`.

**Purpose:** Manage local app users/roles, optional PINs, active status, the local app lock, and sign-out.

**Visible UI and actions:**

- Users and roles title/subtitle and close button.
- Lock app switch.
- User cards with name, current-user marker, role, PIN-set marker, inactive marker, and edit affordance.
- Floating add button.
- In-page add/edit modal with name, Owner/Manager/Driver/Viewer role, optional secure numeric PIN, and Active switch.
- Sign out button when the lock is enabled.
- Long-press a user for delete confirmation.

**Inputs and actions:** Add/edit/deactivate users, choose roles, set/clear PIN text, enable/disable local lock, sign out, delete, or close.

**State and data:** Reads and writes `SessionContext` and the local `users` table. The database seeds a default Owner on first initialization and refuses to delete the last remaining owner.

**Validation and states:** Name is required. PIN has no minimum-length enforcement despite the “4+ digits” placeholder. There is no loading indicator, modal saving state, or caught error state. The list has an empty state. Deleting the last owner silently performs no deletion after confirmation.

**Navigation destinations:** `router.back()`.

**Access:** The entire screen requires `manageUsers`; other roles see a no-access message. The lock control and local user management are local-only and are not remote account administration.

### 31. Application settings

**Route and source:** `/app-settings` from `src/app/app-settings.tsx`.

**Purpose:** Persist formatting, unit, language, reminder, and notification preferences.

**Visible UI and actions:**

- Formats: theme, language, date format, currency, three-decimal display, and decimal display.
- Units: informational default odometer unit, fill-up unit, and efficiency unit.
- Reminders: advance distance, best notification time, refueling/tire-pressure/gas-station switches.
- A live formatting example.
- Bottom option sheets for date, currency, fill unit, and efficiency; currency supports a custom symbol/code.
- Close button.

**Inputs and actions:** Most changes save immediately through `update`. Language persists to AsyncStorage, updates i18n/RTL, and mirrors to SQLite. Close uses back when possible, otherwise replaces with `/settings`.

**State and data:** Reads persisted `AppSettings`; local text state holds reminder distance/time and custom-currency fields while the context remains the persisted source of truth.

**Validation and states:** Custom currency requires both nonempty symbol and code, with no visible error when missing. Reminder distance persists only when finite and nonnegative. Notification time persists only when valid 24-hour `HH:MM`. Invalid text remains local but the last valid value stays persisted. There is no initial loading, saving, or caught error state. Odometer unit is intentionally read-only here and changes per vehicle.

**Navigation destinations:** `router.back()` or `/settings` as a close fallback.

**Access:** No screen-specific role gate. More controls visibility of some rows, but a directly reachable settings screen itself is not restricted.

### 32. Local lock

**Route and source:** `/lock` from `src/app/lock.tsx`.

**Purpose:** Gate the local application when app lock is enabled and no local user is signed in.

**Visible UI and actions:** App icon treatment, app name/slogan, explanatory subtitle, active-user radio cards with names/roles, optional secure numeric PIN field, inline wrong-PIN error, and Unlock button.

**Inputs and actions:** Select an active local user, enter a PIN when that profile has one, unlock, or have the root gate replace navigation here.

**State and data:** Loads all local users, filters inactive profiles, and reads lock/session state from `SessionContext`. `signIn` verifies active status and exact PIN when present, stores `session_user_id` in `app_settings`, and restores the user. Successful unlock replaces the route with `/`.

**Validation and states:** A wrong PIN clears the field and shows an inline error. A profile without a PIN unlocks without a PIN. There is no explicit loading state. If no active users exist, the list is empty and Unlock is a no-op. When locking is disabled or the session is already unlocked, the screen returns null and redirects appropriately.

**Navigation destinations:** `/` through `router.replace`; no remote authentication destination exists.

**Access:** This is the local lock boundary. It uses the same local role model as the rest of the app and does not use remote credentials or device biometrics.

### 33. About

**Route and source:** `/about` from `src/app/about.tsx`.

**Purpose:** Identify the app and state the privacy model in short form, and link to the full privacy policy.

**Visible UI and actions:** Header with title and close button; app card with icon, app name, slogan and the version read from `appVersion()`; a "Your privacy" section listing four highlights (stored only on your device, the developer collects nothing, no account or sign-up, no tracking or ads) and a Privacy policy row; and a closing note about offline use and backups.

**Inputs and actions:** Press the close button to go back (or replace with `/settings` when there is no history), or press the Privacy policy row to open `/privacy`.

**State and data:** Static translated content only. The version string comes from `appVersion()` in `src/backup/index.ts` so it can never drift from the build. Nothing is read from the database.

**Validation and states:** No loading, validation, empty, or error state.

**Navigation destinations:** `/privacy`, and back to the previous screen or `/settings`.

**Access:** No screen-specific role gate.

### 34. Privacy policy

**Route and source:** `/privacy` from `src/app/privacy.tsx`.

**Purpose:** Long-form privacy policy describing what is stored, where, and what is never collected.

**Visible UI and actions:** Header with title and close button, an intro paragraph, thirteen policy sections in a fixed order (summary, where your data is stored, what the developer collects, no tracking/analytics/advertising, what the app can access, photos and attachments, reminders and notifications, backups and exports, permissions, deleting your data, devices and transfers, children, changes to this policy), and an effective date footer.

**Inputs and actions:** Scroll to read; press the close button to go back (or replace with `/about` when there is no history).

**State and data:** Static translated content only, from the `about` namespace in `src/locales/<language>/about.json`. Section order is declared in the screen, not in the locale files, so translations cannot reorder the policy.

**Validation and states:** No loading, validation, empty, or error state.

**Navigation destinations:** Back to the previous screen or `/about`.

**Access:** No screen-specific role gate.

## Layout-only route files

These modules shape navigation but are not counted among the 34 screens.

| Source                                   | Effective route/layout | Role                                                                                                                                                      |
| ---------------------------------------- | ---------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `src/app/_layout.tsx`                    | Root                   | Fonts, i18n, SQLite, settings/session providers, notification configuration, lock gate, root stack, modal presentation, and all root screen registration. |
| `src/app/(tabs)/_layout.tsx`             | `/(tabs)`              | Registers Garage, Reports, More/Settings, and the hidden Maintenance and Logs tab parents; installs the custom tab bar.                                   |
| `src/app/(tabs)/logs/_layout.tsx`        | `/logs` branch         | Headerless stack for `/logs` and `/logs/expenses`.                                                                                                        |
| `src/app/(tabs)/maintenance/_layout.tsx` | `/maintenance` branch  | Headerless stack for maintenance records, reminders, and drivers.                                                                                         |

## End-to-end user flows

### First launch and onboarding

1. The app initializes fonts, offline translations, SQLite, seeded lists, checklist templates, and a local Owner profile.
2. `useOnboarding` reads `vehico_onboarding_completed` from AsyncStorage. While the flag is unset and the garage is empty, the root stack replaces the current route with `/onboarding/welcome`.
3. `/onboarding/welcome` states the privacy model. Continue opens `/onboarding/language`.
4. `/onboarding/language` persists the chosen language (AsyncStorage `app_language`, mirrored into the SQLite `language` setting) and applies the layout direction. Continue opens the feature tour.
5. The feature tour (`/onboarding/features/*`) shows six steps with a progress bar. `Skip tour` leaves the tour and opens `/onboarding/vehicle`.
6. `/onboarding/vehicle` creates the first vehicle. Saving completes onboarding and opens the app.
7. Escape hatches: `Skip setup` on the language screen and `Skip — add your first car later` on the vehicle screen both complete onboarding and open the app without a vehicle. The Garage empty state then offers `Add car`.
8. The flag is a single shared snapshot (`src/hooks/useOnboarding.ts`), so the root gate stops redirecting as soon as any screen completes or skips onboarding.

### Adding a vehicle outside onboarding

1. With no lock enabled, the root stack opens `/`.
2. Garage initially has no selected vehicle. Its empty state opens `/vehicle-form`.
3. The user supplies required make/model data, optionally chooses year, plate, photo, vehicle/equipment type, fuel type, meter unit, and driver, then saves.
4. The modal closes and Garage reloads the vehicle list, saves that vehicle as `lastVehicleId`, and builds its dashboard.

A different path is More → Manage cars → Add car. Both paths use the same modal and persistence layer.

### Record capture and review

1. From Garage, the user selects a vehicle.
2. The user presses the center add button and chooses Fuel, Expense, Service, Reminder, Reading, Route, Checklist, or Income.
3. The corresponding modal resolves the requested or last vehicle and prefills current context such as date/time, latest meter, latest price, or checklist template.
4. The user enters and validates record-specific values, then saves to SQLite.
5. Fuel, expense, service, and reading writes synchronize the vehicle's stored meter.
6. On returning to a focus-refreshed screen, the new record appears in Garage, History, a dedicated list, or a report.

For a viewer, the central sheet is disabled, but direct route access is not comprehensively blocked by the current role implementation.

### Fuel, expense, and service review

1. Garage shows a mixed timeline for the selected vehicle.
2. Expanding a row reveals details and View, Edit, and Delete.
3. View opens `/log-view` with `kind` and `id`.
4. Edit opens the matching dedicated form with `id`.
5. Delete uses a confirmation alert and the corresponding database deletion function, followed by a reload.
6. History provides the same mixed, date-descending view for all completed timeline-eligible records.
7. `/logs` and `/logs/expenses` provide dedicated fuel and expense lists in their hidden tab branch.

### Checklist lifecycle

1. The user opens `/checklists` from More, Garage, or a checklist edit action.
2. They select a vehicle, optionally administer templates/items, and press add.
3. `/checklist-form` copies the selected template into a new run and lets the user check items.
4. Saving creates `checklist_runs` and owned `checklist_run_items` rows.
5. Back on `/checklists`, the run appears under Pending until at least one item exists and all items are checked.
6. Toggling the final item moves it to Completed; Garage and History then include it in their completed-checklist summaries.

### Maintenance reminder lifecycle

1. The user creates a maintenance or expense reminder with a category, date or meter due value, and optional recurrence.
2. Reminders appears as a custom-tab destination and loads active reminders for the selected vehicle.
3. Date reminders are scheduled as local OS notifications when Garage or Reminders synchronizes schedules. Meter/date reminders that have become due receive an immediate local notification once.
4. Mark as done opens the matching service or expense form with `reminderId`.
5. The form prefills title, category, meter, and notes.
6. Saving the new record calls `completeReminder`. A recurring reminder advances its due date or meter and remains pending; a one-time reminder becomes done.

### Fleet and income flow

1. More → Fleet opens the current-month fleet summary.
2. Each vehicle card shows current-month income, spend, net, reminders, and cost metrics.
3. Fleet Report broadens the view to the current month, three months, 12 months, or all time and provides cross-vehicle rankings and charts.
4. Garage’s income shortcut opens `/incomes` for the selected vehicle.
5. Adding income can link it to an existing route and driver.
6. Income totals feed the Reports income section and Fleet aggregates.

### Lists, categories, and reports

1. More → Manage data lists all 12 reusable categories and counts.
2. Selecting one opens `/list-editor`.
3. Users can add, rename, and delete values; driver values use the driver table, while other values use `data_lists`.
4. Form pickers can also add values inline while filling a record.
5. Expense-category rows are read-only shortcuts into `/expense-report`, where period totals can be reviewed across vehicles.

### Local users, lock, and sign-out

1. An owner opens More → Users and roles.
2. The owner adds local profiles, assigns roles, optionally enters PIN text, and activates them.
3. Enabling Lock app persists the local lock flag and clears the current in-memory user.
4. `AppGate` immediately replaces the current route with `/lock` on the next effect cycle.
5. The person selects an active profile and enters its PIN if one is set.
6. Successful sign-in persists the selected local user ID and replaces `/lock` with `/`.
7. Users → Sign out deletes the selected session ID and returns to `/lock`.
8. Disabling the lock removes the mandatory gate; the saved user, if any, is restored when the session context updates.

This flow is entirely local. It does not contact an identity provider and does not use a remote account or token.
