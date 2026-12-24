// Port of legacy-rn/test/integration/db/insurance.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/insurance/insurance.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';

void main() {
  late AppDatabase db;
  late InsuranceRepository repo;
  late int car, van;

  InsurancePolicyInput policy({
    int? vehicleId,
    String provider = 'Acme Insurance',
    String? policyNumber = 'POL-1',
    num? premium = 1200,
    num? deductible,
    num? coverageAmount,
    String? currency,
    String? endDate = '2026-12-31',
    PolicyStatus? status,
    String? notes,
  }) => InsurancePolicyInput(
    vehicleId: vehicleId ?? car,
    provider: provider,
    policyNumber: policyNumber,
    policyType: 'Comprehensive',
    premium: premium,
    deductible: deductible,
    coverageAmount: coverageAmount,
    currency: currency,
    startDate: '2026-01-01',
    endDate: endDate,
    status: status,
    notes: notes,
  );

  InsurancePolicyInput copy(InsurancePolicy c, {String? provider}) =>
      InsurancePolicyInput(
        vehicleId: c.vehicleId,
        provider: provider ?? c.provider,
        policyNumber: c.policyNumber,
        policyType: c.policyType,
        premium: c.premium,
        currency: c.currency,
        deductible: c.deductible,
        coverageAmount: c.coverageAmount,
        startDate: c.startDate,
        endDate: c.endDate,
        status: c.status,
        notes: c.notes,
        attachments: c.attachments,
      );

  setUp(() async {
    db = openMemoryDatabase();
    repo = InsuranceRepository(db);
    final vehicles = VehicleRepository(db);
    car = (await vehicles.create(const NewVehicle(make: 'A', model: 'Car')))!
        .id;
    van = (await vehicles.create(const NewVehicle(make: 'A', model: 'Van')))!
        .id;
  });
  tearDown(() => db.close());

  group('crud', () {
    test('round-trips every field', () async {
      final created = (await repo.create(
        policy(
          deductible: 500,
          coverageAmount: 250000,
          currency: 'USD',
          notes: 'Comprehensive, garage kept',
        ),
      ))!;
      final read = (await repo.byId(created.id))!;
      expect(read.deductible, 500);
      expect(read.coverageAmount, 250000);
      expect(read.currency, 'USD');
      expect(read.notes, 'Comprehensive, garage kept');
      expect(read.provider, 'Acme Insurance');
      expect(read.policyNumber, 'POL-1');
      expect(read.endDate, '2026-12-31');
    });

    test('defaults premium to 0 and status to active', () async {
      final created = (await repo.create(policy(premium: null)))!;
      expect(created.premium, 0);
      expect(created.status, PolicyStatus.active);
    });

    test('normalises blank optional strings to null', () async {
      final created = (await repo.create(
        policy(policyNumber: '   ', notes: ''),
      ))!;
      expect(created.policyNumber, isNull);
      expect(created.notes, isNull);
    });

    test('updates one policy and leaves others alone', () async {
      final first = (await repo.create(policy(provider: 'One')))!;
      final second = (await repo.create(policy(provider: 'Two')))!;
      final updated = await repo.update(
        first.id,
        copy(first, provider: 'Renamed'),
      );
      expect(updated!.provider, 'Renamed');
      expect((await repo.byId(second.id))!.provider, 'Two');
    });

    test('null when updating or reading a missing row', () async {
      expect(await repo.byId(9999), isNull);
      final any = (await repo.create(policy()))!;
      expect(await repo.update(9999, copy(any)), isNull);
    });

    test('deletes, reporting whether it existed', () async {
      final created = (await repo.create(policy()))!;
      expect(await repo.delete(created.id), isTrue);
      expect(await repo.delete(created.id), isFalse);
      expect(await repo.byId(created.id), isNull);
    });

    test('cascades when the vehicle is deleted', () async {
      await repo.create(policy());
      await db.customStatement('DELETE FROM vehicles WHERE id = ?', [van]);
      expect(await repo.list(car), hasLength(1));
      await db.customStatement('DELETE FROM vehicles WHERE id = ?', [car]);
      expect(await repo.list(), isEmpty);
    });

    test('filters by vehicle; null means the fleet', () async {
      await repo.create(policy(vehicleId: car));
      await repo.create(policy(vehicleId: van));
      expect(await repo.list(car), hasLength(1));
      expect(await repo.list(van), hasLength(1));
      expect(await repo.list(), hasLength(2));
    });
  });

  group('effectiveStatus', () {
    PolicyStatus eff(PolicyStatus s, String? end) =>
        effectiveStatus((status: s, endDate: end), '2026-06-01');

    test('keeps a stored status that has not lapsed', () {
      expect(eff(PolicyStatus.active, '2026-12-31'), PolicyStatus.active);
      expect(eff(PolicyStatus.pending, null), PolicyStatus.pending);
      expect(eff(PolicyStatus.cancelled, null), PolicyStatus.cancelled);
    });
    test('derives expired from a past end date', () {
      expect(eff(PolicyStatus.active, '2026-01-01'), PolicyStatus.expired);
    });
    test('an end date of today is still active', () {
      expect(eff(PolicyStatus.active, '2026-06-01'), PolicyStatus.active);
    });
    test('never resurrects a cancelled policy', () {
      expect(eff(PolicyStatus.cancelled, '2020-01-01'), PolicyStatus.cancelled);
    });
  });

  group('daysUntilExpiry', () {
    test('counts whole days, positive and negative', () {
      expect(daysUntilExpiry('2026-06-11', '2026-06-01'), 10);
      expect(daysUntilExpiry('2026-05-22', '2026-06-01'), -10);
      expect(daysUntilExpiry('2026-06-01', '2026-06-01'), 0);
    });
    test('is null for an open-ended policy', () {
      expect(daysUntilExpiry(null, '2026-06-01'), isNull);
    });
  });

  group('summary', () {
    test('counts actives, expiries and the annual premium', () async {
      await repo.create(policy(premium: 1000, endDate: '2026-12-31'));
      await repo.create(policy(premium: 400, endDate: '2026-06-10'));
      await repo.create(policy(premium: 9999, endDate: '2025-01-01'));
      final s = await repo.summary(today: '2026-06-01');
      expect(s.activeCount, 2);
      expect(s.activeAnnualPremium, 1400);
      expect(s.cheapestActivePremium, 400);
      expect(s.expiringSoonCount, 1);
      expect(s.expiredCount, 1);
    });

    test('ignores cancelled and pending premiums', () async {
      await repo.create(policy(premium: 100));
      await repo.create(policy(premium: 500, status: PolicyStatus.cancelled));
      await repo.create(policy(premium: 700, status: PolicyStatus.pending));
      final s = await repo.summary(today: '2026-06-01');
      expect(s.activeAnnualPremium, 100);
      expect(s.activeCount, 1);
    });

    test('is all zeroes for an empty fleet', () async {
      final s = await repo.summary(today: '2026-06-01');
      expect(s, (
        activeCount: 0,
        expiringSoonCount: 0,
        expiredCount: 0,
        activeAnnualPremium: 0,
        cheapestActivePremium: null,
      ));
    });

    test('scopes to a vehicle', () async {
      await repo.create(policy(vehicleId: car, premium: 10));
      await repo.create(policy(vehicleId: van, premium: 20));
      expect(
        (await repo.summary(
          vehicleId: car,
          today: '2026-06-01',
        )).activeAnnualPremium,
        10,
      );
      expect((await repo.summary(today: '2026-06-01')).activeAnnualPremium, 30);
    });
  });

  test('active returns only policies in force', () async {
    await repo.create(policy(endDate: '2026-12-31'));
    await repo.create(policy(endDate: '2020-01-01'));
    await repo.create(policy(status: PolicyStatus.cancelled));
    final active = await repo.active(today: '2026-06-01');
    expect(active, hasLength(1));
    expect(active.single.endDate, '2026-12-31');
  });

  group('cancel', () {
    test('keeps the row but stops it counting', () async {
      final created = (await repo.create(policy()))!;
      final cancelled = await repo.cancel(created.id);
      expect(cancelled!.status, PolicyStatus.cancelled);
      expect(await repo.byId(created.id), isNotNull);
      expect(await repo.active(today: '2026-06-01'), isEmpty);
    });
    test('null for a missing row', () async {
      expect(await repo.cancel(9999), isNull);
    });
  });
}
