# Smart Maintenance Reminders — Phase 1

Odometer, date, or whichever comes first. This document is the Phase 1
architecture record: schema, repository, engine, UI, dashboard, reports,
migration, and test plan.

---

## 1. Database Schema

`maintenance_schedules`, created in the idempotent `MIGRATIONS` script in
`src/db/database.ts`, linked to `vehicles(id)` with `ON DELETE CASCADE`:

```sql
CREATE TABLE IF NOT EXISTS maintenance_schedules (
  id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
  vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'Other',
  distance_interval INTEGER,      -- NULL disables the distance trigger
  time_interval_days INTEGER,     -- NULL disables the date trigger
  last_distance INTEGER,
  last_service_date TEXT,
  next_due_distance INTEGER,
  next_due_date TEXT,
  status TEXT NOT NULL DEFAULT 'normal',  -- cache only; reads re-derive
  notes TEXT,
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS idx_maintenance_schedules_vehicle_id
  ON maintenance_schedules (vehicle_id);
```

Design decisions:

- **NULL disables a trigger.** `distance_interval` alone = distance-based,
  `time_interval_days` alone = date-based, both = hybrid ("whichever comes
  first"). Both NULL is a schedule that can never come due, so the repository
  rejects it (`no_trigger`) rather than relying on the schema.
- **`status` is a cache.** `normal | due_soon | overdue` (stored lowercase).
  Every read path calls `evaluateSchedule()`, which recomputes the status from
  the current odometer and date, so a stale stored value can never hide an
  overdue service.
- **Units follow the vehicle.** `distance_interval` and `last_distance` are in
  the owning vehicle's odometer unit (km / mi / hours). A schedule carries no
  unit of its own.

## 2. Repository Methods

`src/db/maintenanceSchedules.ts`:

| Method | Purpose |
| --- | --- |
| `getMaintenanceSchedules(db, vehicleId?)` | Raw rows, scoped by vehicle or fleet-wide |
| `getMaintenanceScheduleById(db, id)` | One row or null |
| `evaluateSchedules(db, vehicleId?, today?)` | Rows + derived `effectiveStatus` and `daysUntilDue` — the read path everything uses |
| `createMaintenanceSchedule(db, input, today?)` | Validates a trigger exists, computes next-due, inserts. Returns `{ ok: false, reason: 'no_trigger' }` when neither interval is set |
| `updateMaintenanceSchedule(db, id, input, today?)` | Same validation and recompute, then update |
| `deleteMaintenanceSchedule(db, id)` | Delete; reports whether the row existed |
| `completeMaintenanceSchedule(db, id, atDistance?, atDate?)` | Records the service and rolls BOTH clocks forward from the completion moment |
| `summarizeMaintenanceSchedules(db, vehicleId?, today?)` | Dashboard counts: total, due soon, overdue, completed this month |

## 3. Reminder Engine

`src/db/maintenanceScheduleEngine.ts` — pure functions, no clock, no database.
`today` and `odometer` are always passed in.

- `scheduleTrigger(schedule)` — classifies `distance | date | hybrid | none`.
- `computeNextDue(schedule, fallbackOdometer, fallbackToday)` — computes each
  half only when its trigger is configured, so a date-only schedule has no
  phantom odometer target. Hybrid computes both: `next_due_distance` and
  `next_due_date`.
- `effectiveScheduleStatus(...)` — OVERDUE beats DUE_SOON (both clocks can be
  past). DUE_SOON by date = within 30 days (`DUE_SOON_DAYS`); by distance =
  within max(500, 5% of interval) — a ratio, so short intervals still warn.
- `daysUntilDue(...)` — the MINIMUM runway of the two clocks, which is exactly
  "whichever comes first". Distance runway is converted to days with the
  schedule's own historical km/day (`estimateKmPerDay`); when no honest
  history exists the date clock wins alone.
- `SCHEDULE_TEMPLATES` — the 13 named services (Oil Change … Tire
  Replacement) plus Custom, each with manufacturer-typical intervals; null on
  an axis is meaningful (brake fluid is date-only, cabin filter is
  distance-only, oil is hybrid).

**Notifications** (`src/db/maintenanceScheduleNotifications.ts`) bridge into
the existing reminder architecture instead of duplicating it: the engine
generates `reminders` rows (kind `maintenance`, tagged `[schedule:<id>]` in
the description) for DUE_SOON and OVERDUE schedules, and the existing
`remindersDueForNotification` + `syncReminderNotifications` pipeline schedules
the OS notifications. Sync is **idempotent** — one reminder per schedule,
updated in place, deleted when the schedule returns to NORMAL or is removed —
and runs on dashboard focus. Hand-made reminders are never touched.

## 4. UI Screens

- **`/maintenance-schedules`** (`src/app/maintenance-schedules.tsx`) — list
  with status chips sorted overdue → due soon → normal, vehicle scope in the
  URL (Reports-Center style), swipe-to-delete, FAB to create, tiles for the
  summary counts. Read path is always `evaluateSchedules`.
- **`/maintenance-schedule-form`** (`src/app/maintenance-schedule-form.tsx`) —
  create/edit keyed off `id`. Template picker pre-fills (does not constrain)
  name/category/intervals; Custom starts blank. At least one interval
  required, validated field-level before save. "Mark serviced" completes the
  schedule and rolls both clocks forward.

Registered in `src/app/_layout.tsx`; entry points from the Dashboard
("View all" on the schedules section) and Settings.

## 5. Dashboard Integration

The Dashboard (`src/app/(tabs)/index.tsx`) runs
`summarizeMaintenanceSchedules(db, selectedId)` on focus and renders three
StatCards:

- **Due Soon** (`dueSoonCount`, amber)
- **Overdue** (`overdueCount`, danger)
- **Completed This Month** (`completedThisMonthCount`, green) — schedules whose
  `last_service_date` falls in the current calendar month.

Counts come from the derived status, so a stale cached column cannot
under-report overdue work. On focus the dashboard also triggers
`syncScheduleReminders` → `syncReminderNotifications`, which is what generates
notifications automatically.

## 6. Reports Integration

New **Maintenance** tab in the Reporting Center (`src/reports/schedules.ts`,
wired in `src/app/(tabs)/reports.tsx`), with widgets:

- **Upcoming Services** — count of `due_soon` + `overdue` (the actionable
  set).
- **Overdue Services** — count of `overdue`.
- **Average Maintenance Interval** — average of non-null distance intervals,
  broken down per odometer unit when the fleet mixes km/mi/hours (10,000 km
  and 3,000 miles is not 6,500 of anything); `null` renders as an em dash when
  no distance-based plans exist.

Schedules are deliberately NOT date-filtered: a schedule is a standing plan,
not a dated fact, and "this month" filtering would let a user be told nothing
is overdue — the one thing the tab exists to prevent.

## 7. Migration Plan

1. The table is added to the idempotent `MIGRATIONS` script, so both fresh
   installs and upgrades get it on next launch (`CREATE TABLE IF NOT EXISTS` +
   `IF NOT EXISTS` index — safe to run repeatedly).
2. No existing table is altered; no data is backfilled. Existing `reminders`
   rows are untouched — schedule-generated rows are tagged `[schedule:<id>]`
   and reconciled separately, so hand-made reminders survive every sync.
3. Rollout is read-compatible: an older app version that never queries the
   table is unaffected; a newer version starting from an empty table simply
   shows zero schedules.
4. Backup JSON: the table is covered by the existing full-database export
   path like every other table.

## 8. Test Plan

**464 / 464 tests pass** (baseline was 395; all suites green: `npx jest --ci`,
`tsc --noEmit`, `expo lint` — 0 errors).

- `test/unit/db/maintenance-schedules.test.ts` — trigger classification;
  date arithmetic across month/year boundaries; next-due computation with and
  without a service anchor (hybrid included); status for NORMAL / DUE_SOON by
  distance / DUE_SOON by date / OVERDUE past either clock / no-trigger never
  overdue; **hybrid: whichever comes first** (either clock close, both must
  have runway for NORMAL, overdue on either, smaller runway wins);
  `daysUntilDue` (zero, never negative, null without a clock, km/day derived
  only from real history); all 14 templates; repository CRUD, vehicle scoping,
  cascade delete, `no_trigger` rejection, zero-as-unconfigured; completion
  rolling both clocks forward; derived status beating the stored column;
  dashboard summary counts.
- Notification generation (same file) — `reminderScheduleId` parsing;
  `desiredScheduleReminders` creates nothing for NORMAL, one row for
  DUE_SOON, updates in place instead of duplicating, deletes when back to
  NORMAL, never touches foreign reminders; `syncScheduleReminders` is
  idempotent across repeated syncs and removes the reminder once serviced.
- `test/unit/reports/schedules.test.ts` — widget set and order; counts split
  by status; stale stored status counted as overdue; average interval per
  unit group, null for empty; date-range irrelevance; unconfigured plans
  never nag; zero interval treated as no interval.
- `test/integration/db/migrations.test.ts` — table shape and upgrade path.
