// Port of the data half of legacy-rn/src/db/database.ts `migrateDatabase`
// (the schema half is `repairSchema`) and of legacy-rn/src/db/startup.ts.
//
// Legacy ran these on every launch, inside one transaction. Each step is
// idempotent or gated on a seed-version key in app_settings, so on a
// current install they change nothing; on an install that skipped releases
// they bring old rows forward exactly as the RN app would have.
import 'dart:async';

import 'package:drift/drift.dart';

import 'database.dart';
import '../lists/lists.dart';
import '../users/users.dart';

/// Legacy `initializeDatabaseForStartup`: runs [runLegacyBootSteps], and
/// retries once when the database is briefly busy or locked. Any other
/// failure, or a second busy one, propagates to the startup error screen.
Future<void> runLegacyBootStepsForStartup(AppDatabase db) async {
  try {
    await runLegacyBootSteps(db);
  } catch (error) {
    if (!isBusyError(error)) rethrow;
    // The transaction rolled back. Retry temporary contention once.
    await runLegacyBootSteps(db);
  }
}

/// Legacy's `SQLITE_BUSY|SQLITE_LOCKED|database (is )?(locked|busy)` test.
bool isBusyError(Object error) => RegExp(
  r'SQLITE_BUSY|SQLITE_LOCKED|database (?:is )?(?:locked|busy)',
  caseSensitive: false,
).hasMatch('$error');

/// The boot data steps, in legacy order, in one transaction.
Future<void> runLegacyBootSteps(AppDatabase db) => db.transaction(() async {
  await backfillLineItems(db);
  await ListRepository(db).ensureSeeded();
  await ensureDriversSeededFromLists(db);
  await ensureVehicleDriverLinks(db);
  await UserRepository(db).ensureDefaultOwner();
  await ensureChecklistsSeeded(db);
  await ensureReminderTemplatesSeeded(db);
});

/// Expense and maintenance records from before split line items get one
/// item for their category or service type. The amount is backfilled only
/// for the single-item legacy case (`HAVING COUNT(*) = 1`): a zero in a real
/// split is a valid value and must survive every boot.
Future<void> backfillLineItems(AppDatabase db) async {
  await db.customStatement('''
    INSERT OR IGNORE INTO expense_items (expense_id, category)
    SELECT id, category FROM expenses
    WHERE category IS NOT NULL AND TRIM(category) != ''
  ''');
  await db.customStatement('''
    UPDATE expense_items SET amount = (
      SELECT e.amount FROM expenses e WHERE e.id = expense_items.expense_id
    )
    WHERE (amount IS NULL OR amount = 0)
      AND expense_id IN (
        SELECT expense_id FROM expense_items
        GROUP BY expense_id HAVING COUNT(*) = 1
      )''');
  await db.customStatement('''
    INSERT OR IGNORE INTO maintenance_items (maintenance_id, service_type)
    SELECT id, service_type FROM maintenance_records
    WHERE service_type IS NOT NULL AND TRIM(service_type) != ''
  ''');
  await db.customStatement('''
    UPDATE maintenance_items SET amount = (
      SELECT m.total_cost FROM maintenance_records m
      WHERE m.id = maintenance_items.maintenance_id
    )
    WHERE (amount IS NULL OR amount = 0)
      AND maintenance_id IN (
        SELECT maintenance_id FROM maintenance_items
        GROUP BY maintenance_id HAVING COUNT(*) = 1
      )''');
}

/// Legacy `ensureDriversSeededFromLists`: driver names stored as plain
/// `data_lists` rows become real drivers, keeping the old row id when it is
/// free so every stored `driver_id` still points at the same person.
Future<void> ensureDriversSeededFromLists(AppDatabase db) async {
  final rows = await db
      .customSelect(
        "SELECT id, name FROM data_lists WHERE category = 'driver' ORDER BY id ASC",
      )
      .get();
  for (final row in rows) {
    final name = row.read<String>('name').trim();
    if (name.isEmpty) continue;
    final existing = await db
        .customSelect(
          'SELECT id FROM drivers WHERE name = ? COLLATE NOCASE',
          variables: [Variable.withString(name)],
        )
        .getSingleOrNull();
    if (existing != null) continue;
    final id = row.read<int>('id');
    final taken = await db
        .customSelect(
          'SELECT id FROM drivers WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingleOrNull();
    if (taken != null) {
      await db.customStatement('INSERT INTO drivers (name) VALUES (?)', [name]);
    } else {
      await db.customStatement('INSERT INTO drivers (id, name) VALUES (?, ?)', [
        id,
        name,
      ]);
    }
  }
  await db.customStatement("DELETE FROM data_lists WHERE category = 'driver'");
}

/// Legacy `ensureVehicleDriverLinks`: the single `vehicles.driver_id` keeps
/// working after the switch to many drivers per vehicle.
///
/// Deliberate change: only drivers that exist are linked. `vehicles.driver_id`
/// has no foreign key, so a stale id made legacy's insert fail the
/// `vehicle_drivers` key on every boot and the app never opened again
/// (legacy test/integration/db/startup-simulation.test.ts characterises it).
Future<void> ensureVehicleDriverLinks(AppDatabase db) => db.customStatement('''
  INSERT OR IGNORE INTO vehicle_drivers (vehicle_id, driver_id)
  SELECT id, driver_id FROM vehicles
  WHERE driver_id IS NOT NULL AND driver_id IN (SELECT id FROM drivers)''');

const checklistSeedKey = 'checklists_seed_version';
const checklistSeedVersion = '1';
const reminderTemplateSeedKey = 'reminder_templates_seed_version';
const reminderTemplateSeedVersion = '1';

/// Legacy `DEFAULT_CHECKLISTS`, verbatim.
const defaultChecklists = <({String name, List<String> items})>[
  (
    name: 'Pre-trip inspection',
    items: [
      'Engine oil level',
      'Coolant level',
      'Brake fluid level',
      'Tire pressure and condition',
      'Lights and signals',
      'Wipers and washer fluid',
      'Fuel level',
      'Mirrors and windows',
    ],
  ),
  (
    name: 'Fuel stop check',
    items: [
      'Record odometer reading',
      'Check tire pressure',
      'Clean windshield',
      'Check engine oil',
      'Top up washer fluid',
    ],
  ),
  (
    name: 'Monthly maintenance check',
    items: [
      'Engine oil and filter',
      'Air filter',
      'Battery terminals',
      'Belts and hoses',
      'Brake pads',
      'Spare tire and tools',
    ],
  ),
  (
    name: 'Long trip preparation',
    items: [
      'Full service check',
      'Spare tire and jack',
      'First aid kit',
      'Emergency triangle',
      'Documents and insurance',
      'Phone charger',
      'Water and snacks',
    ],
  ),
];

/// Legacy `DEFAULT_REMINDER_TEMPLATES`, verbatim: all are odometer-based,
/// repeating maintenance with no time or calendar period.
const defaultReminderTemplates =
    <({String name, String category, String description, int km})>[
      (
        name: 'Tire pressure check',
        category: 'Tires',
        description: 'Check and adjust tire pressure for all tires',
        km: 5000,
      ),
      (
        name: 'Brake inspection',
        category: 'Brakes',
        description: 'Inspect brake pads, rotors, and fluid level',
        km: 10000,
      ),
      (
        name: 'Oil change',
        category: 'Engine',
        description: 'Change engine oil and oil filter',
        km: 10000,
      ),
      (
        name: 'Windshield washer fluid',
        category: 'Fluids',
        description: 'Check and refill windshield washer fluid',
        km: 1000,
      ),
      (
        name: 'Coolant check',
        category: 'Fluids',
        description: 'Check coolant level and condition',
        km: 10000,
      ),
      (
        name: 'Air filter',
        category: 'Engine',
        description: 'Replace engine air filter',
        km: 20000,
      ),
    ];

Future<bool> _seedApplied(AppDatabase db, String key, String version) async =>
    (await db
            .customSelect(
              'SELECT value FROM app_settings WHERE key = ?',
              variables: [Variable.withString(key)],
            )
            .getSingleOrNull())
        ?.read<String>('value') ==
    version;

Future<void> _markSeeded(AppDatabase db, String key, String version) =>
    db.customStatement(
      "INSERT OR REPLACE INTO app_settings (key, value, updated_at) VALUES (?, ?, datetime('now'))",
      [key, version],
    );

/// Legacy `ensureChecklistsSeeded`: once per install, gated on a version key
/// so templates a user deleted are not restored.
Future<void> ensureChecklistsSeeded(AppDatabase db) async {
  if (await _seedApplied(db, checklistSeedKey, checklistSeedVersion)) return;
  for (final template in defaultChecklists) {
    final templateId = await db.customInsert(
      'INSERT INTO checklist_templates (name) VALUES (?)',
      variables: [Variable.withString(template.name)],
    );
    for (final (index, label) in template.items.indexed) {
      await db.customStatement(
        'INSERT INTO checklist_template_items (template_id, label, position) VALUES (?, ?, ?)',
        [templateId, label, index + 1],
      );
    }
  }
  await _markSeeded(db, checklistSeedKey, checklistSeedVersion);
}

/// Legacy `ensureReminderTemplatesSeeded`, gated the same way.
Future<void> ensureReminderTemplatesSeeded(AppDatabase db) async {
  if (await _seedApplied(
    db,
    reminderTemplateSeedKey,
    reminderTemplateSeedVersion,
  )) {
    return;
  }
  for (final t in defaultReminderTemplates) {
    await db.customStatement(
      '''INSERT INTO reminder_templates
           (name, kind, category, description, due_mode, due_odometer, time, frequency_type, frequency_value, period_unit, period_value, repeat_count, is_default)
         VALUES (?, 'maintenance', ?, ?, 'odometer', ?, NULL, 'km', ?, NULL, NULL, 0, 1)''',
      [t.name, t.category, t.description, t.km, t.km],
    );
  }
  await _markSeeded(db, reminderTemplateSeedKey, reminderTemplateSeedVersion);
}
