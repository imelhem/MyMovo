import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/insurance/insurance.dart';
import 'package:mymovo/features/insurance/insurance_form_screen.dart';

import '../../support/form_helpers.dart';

Future<List<InsurancePolicy>> policies(
  WidgetTester tester,
  AppDatabase db,
) async => (await tester.runAsync(() => InsuranceRepository(db).list()))!;

void main() {
  test('parseAmount tells empty from invalid', () {
    expect(parseAmount('  '), isNull);
    expect(parseAmount('12.5'), 12.5);
    expect(parseAmount('0'), 0);
    expect(parseAmount('-1')!.isNaN, isTrue);
    expect(parseAmount('abc')!.isNaN, isTrue);
  });

  testWidgets('adds an open-ended policy with the chosen type and status', (
    tester,
  ) async {
    final db = await openFormAt(tester, '/insurance-form');
    expect(find.byType(InsuranceFormScreen), findsOneWidget);
    expect(find.text('New Policy'), findsOneWidget);
    expect(
      find.text('Optional — leave empty for an open-ended policy'),
      findsOneWidget,
    );
    await tester.enterText(field('Provider'), ' Acme ');
    await tester.enterText(field('Premium'), '1200');
    await tester.enterText(field('Deductible'), '500');
    await tapVisible(tester, find.bySemanticsLabel('Third party'));
    await tapVisible(tester, find.bySemanticsLabel('Pending'));
    await tapVisible(tester, find.text('Add policy'));
    final p = (await policies(tester, db)).single;
    expect(p.vehicleId, testCar);
    expect(p.provider, 'Acme');
    expect(p.premium, 1200);
    expect(p.deductible, 500);
    expect(p.coverageAmount, isNull);
    expect(p.policyType, 'ThirdParty');
    expect(p.status, PolicyStatus.pending);
    expect(p.endDate, isNull);
    expect(find.byType(InsuranceFormScreen), findsNothing);
  });

  testWidgets('checks the provider and the amounts', (tester) async {
    final db = await openFormAt(tester, '/insurance-form');
    await tester.enterText(field('Premium'), '-5');
    await tester.enterText(field('Deductible'), 'abc');
    await tapVisible(tester, find.text('Add policy'));
    expect(find.text('This field is required.'), findsOneWidget);
    expect(find.text('Enter a valid number.'), findsNWidgets(2));
    expect(await policies(tester, db), isEmpty);
  });

  testWidgets('edits a policy: end before start, then clears the end date', (
    tester,
  ) async {
    final db = await openFormAt(
      tester,
      '/insurance-form?id=1',
      seed: (db) async {
        await InsuranceRepository(db).create(
          InsurancePolicyInput(
            vehicleId: testCar,
            provider: 'Acme',
            premium: 300,
            startDate: '2026-06-01',
            endDate: '2026-01-01',
            status: PolicyStatus.cancelled,
          ),
        );
      },
    );
    expect(find.text('Edit Policy'), findsOneWidget);
    expect(fieldText(tester, 'Premium'), '300');
    await tapVisible(tester, find.text('Save changes'));
    expect(find.text('End must not be before start.'), findsOneWidget);
    await tapVisible(tester, find.bySemanticsLabel('Clear end date'));
    await tapVisible(tester, find.text('Save changes'));
    final p = (await policies(tester, db)).single;
    expect(p.endDate, isNull);
    expect(p.status, PolicyStatus.cancelled);
    expect(find.byType(InsuranceFormScreen), findsNothing);
  });
}
