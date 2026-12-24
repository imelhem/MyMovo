// Ports legacy-rn/test/unit/utils/log-validation.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/validation/log_validation.dart';

const today = '2026-10-27';
const draft = LogDraft(
  kind: LogKind.fuel,
  vehicleId: 1,
  date: today,
  category: 'Gasoline',
  amount: 80,
  quantity: 40,
  unitPrice: 2,
  odometer: 200,
);
final history = [
  for (var i = 0; i < 5; i++)
    draft.copyWith(id: i + 1, date: '2026-10-${10 + i}', odometer: 100 + i),
];

List<String> codes(LogDraft d, [List<LogDraft>? h]) => [
  for (final i in checkLog(d, h ?? history, today)) i.code,
];

void main() {
  test('uses a robust median and ignores an outlier', () {
    expect(median([2, 2, 2, 2, 500]), 2);
    expect(
      codes(draft.copyWith(unitPrice: 2), [
        for (final (i, h) in history.indexed)
          h.copyWith(unitPrice: i == 0 ? 500 : 2),
      ]),
      isNot(contains('unusualValue')),
    );
  });

  test('flags high quantity and high/low unit prices independently', () {
    expect(
      [
        for (final i in checkLog(
          draft.copyWith(quantity: 100, unitPrice: 0.5),
          history,
          today,
        ))
          if (i.code == 'unusualValue') i.field,
      ],
      ['quantity', 'unitPrice'],
    );
    expect(codes(draft.copyWith(unitPrice: 5)), contains('unusualValue'));
  });

  test('requires five comparable earlier records and scopes by vehicle, type and category', () {
    for (final rows in [
      history.sublist(1),
      [for (final h in history) h.copyWith(vehicleId: 2)],
      [for (final h in history) h.copyWith(category: 'Diesel')],
      [for (final h in history) h.copyWith(kind: LogKind.income)],
      [for (final h in history) h.copyWith(date: '2027-01-01')],
    ]) {
      expect(
        codes(draft.copyWith(unitPrice: 100), rows),
        isNot(contains('unusualValue')),
      );
    }
  });

  test('uses only the latest ten matching records', () {
    final old = [
      for (var id = 0; id < 20; id++)
        draft.copyWith(id: id + 20, date: '2020-01-01', unitPrice: 100),
    ];
    expect(
      codes(draft.copyWith(unitPrice: 2), [...old, ...history, ...history]),
      isNot(contains('unusualValue')),
    );
  });

  for (final value in [double.nan, double.infinity, -1]) {
    test('blocks invalid numeric values $value', () {
      expect(
        checkLog(draft.copyWith(amount: value), [], today).any(
          (i) => i.code == 'invalidNumber' && i.severity == IssueSeverity.error,
        ),
        isTrue,
      );
    });
  }

  test('warns for free safety service but blocks zero fuel quantity', () {
    expect(
      codes(
        draft.copyWith(
          kind: LogKind.service,
          amount: 0,
          quantity: null,
          unitPrice: null,
        ),
        [],
      ),
      ['zeroCost'],
    );
    expect(codes(draft.copyWith(quantity: 0), []), contains('invalidNumber'));
  });

  test('detects duplicate entries and excludes the record being edited', () {
    final saved = draft.copyWith(id: 1);
    expect(codes(draft, [saved]), contains('duplicate'));
    expect(codes(saved, [saved]), isNot(contains('duplicate')));
  });

  test('allows future reminder dates but flags future logs', () {
    expect(
      codes(draft.copyWith(date: '2027-01-01'), []),
      contains('futureDate'),
    );
    expect(
      codes(
        const LogDraft(
          kind: LogKind.reminder,
          vehicleId: 1,
          date: '2027-01-01',
        ),
        [],
      ),
      isNot(contains('futureDate')),
    );
  });

  test('flags battery capacity and inconsistent historical readings', () {
    expect(
      codes(draft.copyWith(quantity: 100, capacity: 60), []),
      contains('capacity'),
    );
    expect(
      codes(draft.copyWith(date: '2026-10-11', odometer: 99)),
      contains('odometerOrder'),
    );
    expect(
      codes(draft.copyWith(date: '2026-10-11', odometer: 999)),
      contains('odometerOrder'),
    );
  });

  test('uses hour-meter limits and does not apply vehicle speed to equipment hours', () {
    expect(
      codes(draft.copyWith(meterUnit: 'hours', odometer: 500)),
      contains('largeMileage'),
    );
    expect(
      codes(
        draft.copyWith(
          kind: LogKind.route,
          meterUnit: 'hours',
          distance: 5000,
          time: '10:00',
          endDate: today,
          endTime: '11:00',
        ),
        [],
      ),
      isNot(contains('tripSpeed')),
    );
  });

  test('blocks reversed trip meters and warns about implausible speed', () {
    expect(
      codes(draft.copyWith(kind: LogKind.route, startOdometer: 201), []),
      contains('endBeforeStart'),
    );
    expect(
      codes(
        draft.copyWith(
          kind: LogKind.route,
          distance: 500,
          time: '10:00',
          endDate: today,
          endTime: '11:00',
        ),
        [],
      ),
      contains('tripSpeed'),
    );
  });

  test('warns without blocking zero-cost services and expenses', () {
    for (final kind in [LogKind.service, LogKind.expense]) {
      final issues = checkLog(
        LogDraft(kind: kind, vehicleId: 1, date: today, amount: 0),
        [],
        today,
      );
      expect(
        issues.where(
          (i) =>
              i.code == 'zeroCost' &&
              i.field == 'amount' &&
              i.severity == IssueSeverity.warning &&
              i.values == null,
        ),
        hasLength(1),
      );
      expect(issues.any((i) => i.severity == IssueSeverity.error), isFalse);
      expect(
        checkLog(
          LogDraft(kind: kind, vehicleId: 1, date: today, amount: 1),
          [],
          today,
        ).any((i) => i.code == 'zeroCost'),
        isFalse,
      );
    }
  });
}
