// Port of legacy-rn/src/db/lists.ts: the user-editable pick lists (stations,
// service types, places...). Drivers live in their own table but appear here
// as the `driver` category.
import 'package:drift/drift.dart' show Variable;

import '../db/database.dart' show AppDatabase;
import '../drivers/drivers.dart';
import '../sql.dart';
import '../vehicles/vehicles.dart';

/// Legacy `ListCategory`; [key] is the stored `data_lists.category`.
enum ListCategory {
  fuelType('fuel_type'),
  gasStation('gas_station'),
  chargingNetwork('charging_network'),
  serviceType('service_type'),
  expenseCategory('expense_category'),
  incomeSource('income_source'),
  paymentMethod('payment_method'),
  place('place'),
  driver('driver'),
  cargoType('cargo_type'),
  unit('unit'),
  reason('reason');

  const ListCategory(this.key);
  final String key;

  static ListCategory? fromKey(String key) =>
      values.where((c) => c.key == key).firstOrNull;
}

class ListItem {
  const ListItem({
    required this.id,
    required this.category,
    required this.name,
    required this.createdAt,
  });

  final int id;
  final ListCategory category;
  final String name;
  final String createdAt;
}

/// Fuel types are fixed application assets.
class PredefinedListException implements Exception {
  @override
  String toString() => 'Fuel types are predefined';
}

const defaultLists = <ListCategory, List<String>>{
  ListCategory.fuelType: [...vehicleFuelTypes, 'Hydrogen', 'CNG'],
  ListCategory.gasStation: [],
  ListCategory.chargingNetwork: [
    'Tesla Supercharger',
    'Electrify America',
    'Ionity',
    'ChargePoint',
    'EVgo',
    'Wallbox',
    'Other',
  ],
  ListCategory.serviceType: [
    'Oil Change',
    'Front brake',
    'Rear brake',
    'Brake pads',
    'Brake discs',
    'Engine oil',
    'Oil filter',
    'Air filter',
    'Cabin filter',
    'Fuel filter',
    'Spark plugs',
    'Tires',
    'Battery',
    'Timing belt',
    'Wiper blades',
    'Wheel alignment',
    'Clutch',
    'Transmission fluid',
    'Coolant',
    'Brakes fluid',
    'Wheel balance',
    'Tire rotation',
    'Drain oil',
    'Suspension',
    'Wheel bearings',
  ],
  ListCategory.expenseCategory: [
    'Car wash',
    'Cleaning',
    'Finance',
    'Fine',
    'Fuel',
    'Inspections',
    'Insurance',
    'Maintenance',
    'Other',
    'Parking',
    'Payment',
    'Registration',
    'Tax',
    'Tolls',
  ],
  ListCategory.incomeSource: [
    'Client payment',
    'Freight',
    'Rental',
    'Delivery',
    'Tour',
    'Gratuity',
    'Bonus',
    'Other',
  ],
  ListCategory.paymentMethod: [
    'Bank transfer',
    'Cash',
    'Credit card',
    'Debit card',
    'Fuel card',
    'Mobile payment',
  ],
  ListCategory.place: [
    'Home',
    'Work',
    'Gas station',
    'Service center',
    'Parking',
    'Toll plaza',
    'Car wash',
    'Dealership',
    'Insurance office',
    'Registration office',
  ],
  ListCategory.driver: [],
  ListCategory.cargoType: [
    'General cargo',
    'Refrigerated',
    'Fragile',
    'Liquid',
    'Construction materials',
    'Furniture',
    'Documents',
    'Electronics',
    'Food',
    'Livestock',
  ],
  ListCategory.unit: [
    'Ton',
    'Kilogram',
    'Cubic meter',
    'Pallet',
    'Box',
    'Piece',
    'Liter',
    'Trip',
  ],
  ListCategory.reason: [
    'Client delivery',
    'Business trip',
    'Personal',
    'Airport pickup',
    'Cargo transport',
    'Maintenance visit',
    'Meeting',
    'Other',
  ],
};

/// Bump when [defaultLists] gains standard entries (legacy
/// `LIST_SEED_VERSION`).
const listSeedVersion = '2';

String _cleanName(String name) => name.trim().replaceAll(RegExp(r'\s+'), ' ');

List<String> _distinct(Iterable<String?> names) {
  final seen = <String>{};
  return [
    for (final raw in names)
      if (_cleanName(raw ?? '') case final name
          when name.isNotEmpty && seen.add(name.toLowerCase()))
        name,
  ];
}

class ListRepository {
  ListRepository(this._db);
  final AppDatabase _db;

  DriverRepository get _drivers => DriverRepository(_db);

  ListItem _driverItem(Driver d) => ListItem(
    id: d.id,
    category: ListCategory.driver,
    name: d.name,
    createdAt: d.createdAt,
  );

  ListItem _row(Map<String, Object?> d) => ListItem(
    id: d['id'] as int,
    category:
        ListCategory.fromKey(d['category'] as String) ?? ListCategory.place,
    name: d['name'] as String,
    createdAt: d['created_at'] as String,
  );

  /// Sorted by name, case-insensitively (SQLite NOCASE: ASCII only).
  Future<List<ListItem>> items(ListCategory category) async {
    if (category == ListCategory.driver) {
      return [for (final d in await _drivers.all()) _driverItem(d)];
    }
    final rows = await _db
        .customSelect(
          'SELECT * FROM data_lists WHERE category = ? ORDER BY name COLLATE NOCASE ASC',
          variables: [Variable(category.key)],
        )
        .get();
    return [for (final r in rows) _row(r.data)];
  }

  Future<ListItem?> byId(int id) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM data_lists WHERE id = ?',
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    return row == null ? null : _row(row.data);
  }

  /// An existing item with the same cleaned name is returned instead.
  Future<ListItem?> add(ListCategory category, String name) async {
    if (category == ListCategory.fuelType) throw PredefinedListException();
    if (category == ListCategory.driver) {
      final created = await _drivers.create(DriverInput(name: name));
      return created == null ? null : _driverItem(created);
    }
    final clean = _cleanName(name);
    if (clean.isEmpty) return null;
    // One transaction, so last_insert_rowid() belongs to this INSERT.
    return _db.transaction(() async {
      final changed = await _db.customUpdate(
        'INSERT OR IGNORE INTO data_lists (category, name) VALUES (?, ?)',
        variables: sqlArgs([category.key, clean]),
      );
      if (changed == 0) {
        final existing = await _db
            .customSelect(
              'SELECT id FROM data_lists WHERE category = ? AND name = ?',
              variables: sqlArgs([category.key, clean]),
            )
            .getSingleOrNull();
        return existing == null ? null : byId(existing.read<int>('id'));
      }
      final id = await _db
          .customSelect('SELECT last_insert_rowid() AS id')
          .getSingle();
      return byId(id.read<int>('id'));
    });
  }

  Future<void> _guardFuel(int id, ListCategory? category) async {
    if (category == ListCategory.driver) return;
    if (category == ListCategory.fuelType ||
        (await byId(id))?.category == ListCategory.fuelType) {
      throw PredefinedListException();
    }
  }

  /// Renaming onto another item's name keeps the current one. A driver
  /// rename goes through `updateDriver(id, {name})`, which (legacy quirk)
  /// clears the driver's other details.
  Future<ListItem?> rename(
    int id,
    String name, [
    ListCategory? category,
  ]) async {
    await _guardFuel(id, category);
    if (category == ListCategory.driver ||
        (category == null && await _isDriverRow(id))) {
      final updated = await _drivers.update(id, DriverInput(name: name));
      return updated == null ? null : _driverItem(updated);
    }
    final clean = _cleanName(name);
    if (clean.isEmpty) return null;
    final current = await byId(id);
    if (current == null) return null;
    final conflict = await _db
        .customSelect(
          'SELECT id FROM data_lists WHERE category = ? AND name = ? AND id != ?',
          variables: sqlArgs([current.category.key, clean, id]),
        )
        .getSingleOrNull();
    if (conflict != null) return current;
    await _db.customUpdate(
      'UPDATE data_lists SET name = ? WHERE id = ?',
      variables: sqlArgs([clean, id]),
    );
    return byId(id);
  }

  Future<void> delete(int id, [ListCategory? category]) async {
    await _guardFuel(id, category);
    if (category == ListCategory.driver ||
        (category == null && await _isDriverRow(id))) {
      await _drivers.delete(id);
      return;
    }
    await _db.customUpdate(
      'DELETE FROM data_lists WHERE id = ?',
      variables: [Variable(id)],
    );
  }

  /// Without a category, an id is a driver only when no `data_lists` row
  /// has it: the two id sequences are independent and can collide.
  Future<bool> _isDriverRow(int id) async {
    final driver = await _db
        .customSelect(
          'SELECT id FROM drivers WHERE id = ?',
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    return driver != null && await byId(id) == null;
  }

  Future<List<Map<String, Object?>>> _rows(String sql) async => [
    for (final r in await _db.customSelect(sql).get()) r.data,
  ];

  /// Legacy `getUsageCounts`: how many records use each name.
  Future<Map<String, int>> usageCounts(ListCategory category) async {
    final counts = <String, int>{};
    void tally(Iterable<Object?> names) {
      for (final raw in names) {
        final name = _cleanName(raw as String? ?? '');
        if (name.isNotEmpty) counts[name] = (counts[name] ?? 0) + 1;
      }
    }

    void grouped(List<Map<String, Object?>> rows, String column) {
      for (final r in rows) {
        final name = _cleanName(r[column] as String? ?? '');
        if (name.isNotEmpty) counts[name] = r['c'] as int;
      }
    }

    Future<void> places(String table) async {
      final rows = await _rows(
        'SELECT location_id, COUNT(*) AS c FROM $table WHERE location_id IS NOT NULL GROUP BY location_id',
      );
      for (final r in rows) {
        final place = await _db
            .customSelect(
              'SELECT name FROM data_lists WHERE id = ?',
              variables: [Variable(r['location_id'])],
            )
            .getSingleOrNull();
        final name = place?.read<String>('name');
        if (name != null && name.isNotEmpty) {
          counts[name] = (counts[name] ?? 0) + (r['c'] as int);
        }
      }
    }

    switch (category) {
      case ListCategory.fuelType:
        tally([
          for (final r in await _rows(
            'SELECT fuel_type FROM fuel_logs WHERE fuel_type IS NOT NULL',
          ))
            r['fuel_type'],
          for (final r in await _rows(
            'SELECT fuel_type FROM vehicles WHERE fuel_type IS NOT NULL',
          ))
            r['fuel_type'],
        ]);
      case ListCategory.gasStation:
        tally([
          for (final r in await _rows(
            'SELECT station FROM fuel_logs WHERE station IS NOT NULL',
          ))
            r['station'],
        ]);
      case ListCategory.chargingNetwork:
        grouped(
          await _rows(
            'SELECT charging_network, COUNT(*) AS c FROM fuel_logs WHERE charging_network IS NOT NULL GROUP BY charging_network',
          ),
          'charging_network',
        );
      case ListCategory.serviceType:
        tally([
          for (final r in await _rows(
            'SELECT service_type FROM maintenance_records WHERE service_type IS NOT NULL',
          ))
            r['service_type'],
        ]);
      case ListCategory.expenseCategory:
        grouped(
          await _rows('''SELECT category, COUNT(DISTINCT expense_id) AS c FROM (
               SELECT id AS expense_id, category FROM expenses WHERE category IS NOT NULL
               UNION
               SELECT expense_id, category FROM expense_items
             )
             GROUP BY category'''),
          'category',
        );
      case ListCategory.incomeSource:
        grouped(
          await _rows(
            'SELECT source, COUNT(*) AS c FROM incomes WHERE source IS NOT NULL GROUP BY source',
          ),
          'source',
        );
      case ListCategory.paymentMethod:
        tally([
          for (final r in await _rows(
            'SELECT payment_method FROM expenses WHERE payment_method IS NOT NULL',
          ))
            r['payment_method'],
        ]);
      case ListCategory.place:
        // Expenses set the count; services add to it (legacy).
        final expenseRows = await _rows(
          'SELECT location_id, COUNT(*) AS c FROM expenses WHERE location_id IS NOT NULL GROUP BY location_id',
        );
        for (final r in expenseRows) {
          final place = await byId(r['location_id'] as int);
          if (place != null && place.name.isNotEmpty) {
            counts[place.name] = r['c'] as int;
          }
        }
        await places('maintenance_records');
      case ListCategory.driver:
        final byId = await _drivers.usageCounts();
        for (final d in await _drivers.all()) {
          final count = byId[d.id] ?? 0;
          if (count > 0) counts[d.name] = count;
        }
      case ListCategory.cargoType:
        grouped(
          await _rows(
            'SELECT cargo_type, COUNT(*) AS c FROM routes WHERE cargo_type IS NOT NULL GROUP BY cargo_type',
          ),
          'cargo_type',
        );
      case ListCategory.unit:
        grouped(
          await _rows(
            'SELECT unit, COUNT(*) AS c FROM routes WHERE unit IS NOT NULL GROUP BY unit',
          ),
          'unit',
        );
      case ListCategory.reason:
        grouped(
          await _rows(
            'SELECT reason, COUNT(*) AS c FROM routes WHERE reason IS NOT NULL GROUP BY reason',
          ),
          'reason',
        );
    }
    return counts;
  }

  /// Legacy `ensureListSeeded`: additive, once per [listSeedVersion], so
  /// items the user deleted stay deleted until the next bump.
  Future<void> ensureSeeded() async {
    final applied = await _db
        .customSelect(
          'SELECT value FROM app_settings WHERE key = ?',
          variables: [Variable('data_lists_seed_version')],
        )
        .getSingleOrNull();
    if (applied?.read<String>('value') == listSeedVersion) return;
    for (final category in ListCategory.values) {
      final existing = {
        for (final r
            in await _db
                .customSelect(
                  'SELECT name FROM data_lists WHERE category = ?',
                  variables: [Variable(category.key)],
                )
                .get())
          _cleanName(r.read<String>('name')).toLowerCase(),
      };
      final seen = <String>{};
      for (final raw in [
        ...defaultLists[category]!,
        ...await _sourceNames(category),
      ]) {
        final name = _cleanName(raw);
        final key = name.toLowerCase();
        if (name.isEmpty || seen.contains(key) || existing.contains(key)) {
          continue;
        }
        seen.add(key);
        await _db.customStatement(
          'INSERT OR IGNORE INTO data_lists (category, name) VALUES (?, ?)',
          [category.key, name],
        );
      }
    }
    await _db.customStatement(
      "INSERT OR REPLACE INTO app_settings (key, value, updated_at) VALUES ('data_lists_seed_version', ?, datetime('now'))",
      [listSeedVersion],
    );
  }

  Future<List<String>> _sourceNames(ListCategory category) async {
    Future<List<String>> names(String sql) async =>
        _distinct([for (final r in await _rows(sql)) r['name'] as String?]);
    return switch (category) {
      ListCategory.fuelType => _distinct([
        ...await names(
          'SELECT fuel_type AS name FROM fuel_logs WHERE fuel_type IS NOT NULL',
        ),
        ...await names(
          'SELECT fuel_type AS name FROM vehicles WHERE fuel_type IS NOT NULL',
        ),
      ]),
      ListCategory.gasStation => names(
        'SELECT station AS name FROM fuel_logs WHERE station IS NOT NULL',
      ),
      ListCategory.chargingNetwork => names(
        'SELECT charging_network AS name FROM fuel_logs WHERE charging_network IS NOT NULL',
      ),
      ListCategory.serviceType => names(
        'SELECT service_type AS name FROM maintenance_records WHERE service_type IS NOT NULL',
      ),
      ListCategory.expenseCategory => names(
        'SELECT category AS name FROM expenses WHERE category IS NOT NULL',
      ),
      ListCategory.incomeSource => names(
        'SELECT source AS name FROM incomes WHERE source IS NOT NULL',
      ),
      ListCategory.paymentMethod => names(
        'SELECT payment_method AS name FROM expenses WHERE payment_method IS NOT NULL',
      ),
      ListCategory.place => names('''SELECT dl.name FROM data_lists dl
           JOIN expenses e ON e.location_id = dl.id
           WHERE dl.category = 'place'
           UNION
           SELECT dl.name FROM data_lists dl
           JOIN maintenance_records m ON m.location_id = dl.id
           WHERE dl.category = 'place'
'''),
      ListCategory.driver => names('''SELECT dl.name FROM data_lists dl
           JOIN expenses e ON e.driver_id = dl.id
           WHERE dl.category = 'driver'
           UNION
           SELECT dl.name FROM data_lists dl
           JOIN maintenance_records m ON m.driver_id = dl.id
           WHERE dl.category = 'driver'
'''),
      _ => Future.value(const <String>[]),
    };
  }
}
