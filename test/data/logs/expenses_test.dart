import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/logs/expenses.dart';
import 'package:mymovo/data/sql.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late ExpenseRepository expenses;
  late VehicleRepository vehicles;
  late int car;

  setUp(() async {
    db = openMemoryDatabase();
    expenses = ExpenseRepository(db);
    vehicles = VehicleRepository(db);
    car = (await vehicles.create(
      const NewVehicle(make: 'A', model: 'B', odometer: 100),
    ))!.id;
  });
  tearDown(() => db.close());

  ExpenseInput input({
    String category = 'Parking',
    List<String> categories = const [],
    List<ExpenseItem> items = const [],
    String date = '2026-12-23',
    num? odometer,
    String? paymentMethod,
  }) => ExpenseInput(
    vehicleId: car,
    date: date,
    category: category,
    categories: categories,
    items: items,
    description: null,
    amount: 12.5,
    odometer: odometer,
    paymentMethod: paymentMethod,
    title: 'Peaje autopista',
  );

  group('normalizeExpenseItems (legacy normalizeItems)', () {
    test('cleans names, drops blanks and case-insensitive duplicates', () {
      final items = normalizeExpenseItems(
        '  car   wash ',
        categories: ['Tolls', 'tolls', '   '],
        items: [
          (category: 'Parking ', amount: 10),
          (category: 'PARKING', amount: 99),
        ],
      );
      expect(items, [
        (category: 'Parking', amount: 10),
        (category: 'Tolls', amount: 0),
        (category: 'car wash', amount: 0),
      ]);
    });

    test('non-positive and non-finite amounts become 0', () {
      final items = normalizeExpenseItems(
        'X',
        items: [
          (category: 'A', amount: -5),
          (category: 'B', amount: double.nan),
        ],
      );
      expect(items.map((i) => i.amount), [0, 0, 0]);
    });
  });

  test('create: first normalized item is the primary category', () async {
    final e = await expenses.create(
      input(
        category: 'Tolls',
        items: [(category: 'Parking', amount: 12.5)],
        odometer: 250,
      ),
    );
    expect(e.category, 'Parking');
    expect(e.categories, ['Parking', 'Tolls']);
    expect(e.items.first, (category: 'Parking', amount: 12.5));
    expect(e.discount, 0);
    expect((await vehicles.byId(car))!.odometer, 250);
  });

  test(
    'a primary category without an item row reads with a zero item first',
    () async {
      final id = await db.customInsert(
        "INSERT INTO expenses (vehicle_id, date, category, amount) VALUES (?, '2026-12-01', 'Fuel', 5)",
        variables: sqlArgs([car]),
      );
      await db.customStatement(
        "INSERT INTO expense_items (expense_id, category, amount) VALUES (?, 'Wash', 3)",
        [id],
      );
      final e = (await expenses.byId(id))!;
      expect(e.items, [
        (category: 'Fuel', amount: 0),
        (category: 'Wash', amount: 3),
      ]);
    },
  );

  test('update keeps the payment method when none is given', () async {
    final e = await expenses.create(input(paymentMethod: 'Card'));
    final u = await expenses.update(e.id, input(categories: ['Tolls']));
    expect(u.paymentMethod, 'Card');
    // Legacy quirk, kept: extra categories are pushed before `category`, so
    // the first extra one becomes the primary.
    expect(u.category, 'Tolls');
    expect(u.categories, ['Tolls', 'Parking']);
    final cash = await expenses.update(e.id, input(paymentMethod: 'Cash'));
    expect(cash.paymentMethod, 'Cash');
    expect(cash.categories, ['Parking']);
  });

  test('update of a deleted expense throws; delete removes items', () async {
    final e = await expenses.create(input(categories: ['Tolls']));
    await expenses.delete(e.id);
    expect(await expenses.byId(e.id), isNull);
    final items = await db
        .customSelect('SELECT COUNT(*) AS n FROM expense_items')
        .getSingle();
    expect(items.read<int>('n'), 0);
    expect(
      () => expenses.update(e.id, input()),
      throwsA(isA<LogNotFoundException>()),
    );
  });

  test('list scopes and byCategory matches secondary categories', () async {
    final van = (await vehicles.create(
      const NewVehicle(make: 'V', model: 'W'),
    ))!.id;
    final a = await expenses.create(input(date: '2026-11-01'));
    final b = await expenses.create(
      input(category: 'Tolls', categories: ['Parking'], date: '2026-12-01'),
    );
    final c = await expenses.create(
      ExpenseInput(
        vehicleId: van,
        date: '2026-12-10',
        category: 'Wash',
        description: null,
        amount: 3,
      ),
    );
    expect((await expenses.list(car)).map((e) => e.id), [b.id, a.id]);
    expect((await expenses.list(null)).map((e) => e.id), [c.id, b.id, a.id]);
    expect((await expenses.byCategory('Parking')).map((e) => e.id), [
      b.id,
      a.id,
    ]);
    expect(
      (await expenses.byCategory(
        'Parking',
        fromDate: '2026-11-15',
      )).map((e) => e.id),
      [b.id],
    );
    expect((await expenses.byCategory('Parking', fromDate: '')).length, 2);
  });

  test('items load in batches above the variable limit', () async {
    for (var i = 0; i < itemQueryBatchSize + 3; i++) {
      await db.customStatement(
        "INSERT INTO expenses (vehicle_id, date, category, amount) VALUES (?, '2026-01-01', 'C', 1)",
        [car],
      );
    }
    final all = await expenses.list(car);
    expect(all, hasLength(itemQueryBatchSize + 3));
    expect(all.every((e) => e.categories.single == 'C'), isTrue);
  });
}
