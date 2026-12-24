// Port of legacy-rn/test/unit/utils/monthly-recap.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/activity/activity.dart';
import 'package:mymovo/data/activity/monthly_recap.dart';
import 'package:mymovo/data/logs/fuel_logs.dart';
import 'package:mymovo/data/logs/incomes.dart';
import 'package:mymovo/data/logs/routes.dart';
import 'package:mymovo/data/reminders/reminders.dart';

TimelineItem fuel(
  int id,
  String date,
  num odometer,
  num liters, [
  bool fullTank = true,
]) => FuelItem(
  FuelLog(
    id: id,
    vehicleId: 1,
    date: date,
    time: '12:00',
    odometer: odometer,
    fuelType: 'Diesel',
    liters: liters,
    cost: liters * 2,
    pricePerLiter: null,
    fullTank: fullTank,
    station: null,
    notes: null,
    attachments: null,
    createdAt: '',
    chargingKwh: null,
    chargingSpeedKw: null,
    chargingDurationMin: null,
    chargingType: null,
    chargingStation: null,
    chargingNetwork: null,
    chargingCostPerKwh: null,
    chargingLocation: null,
    batteryCapacityKwh: null,
  ),
);

void main() {
  test('completed months only, spending separate from income', () {
    final items = [
      fuel(1, '2026-09-01', 1000, 40),
      fuel(2, '2026-09-25', 1500, 40),
      fuel(3, '2026-10-10', 2000, 50),
      IncomeItem(
        const Income(
          id: 1,
          vehicleId: 1,
          date: '2026-09-20',
          time: '12:00',
          source: 'Other',
          description: null,
          amount: 100,
          routeId: null,
          driverId: null,
          odometer: null,
          paymentMethod: null,
          notes: null,
          attachments: null,
          createdAt: '',
        ),
      ),
    ];
    final recaps = monthlyRecaps(items, '2026-10-27');
    expect(recaps.keys, ['2026-09']);
    final r = recaps['2026-09']!;
    expect((r.spend, r.income, r.distance, r.efficiency), (160, 100, 500, 8));
  });

  test(
    'full-tank intervals include partial fills; adjacent months compare',
    () {
      final recaps = monthlyRecaps([
        fuel(1, '2026-07-30', 1000, 40),
        fuel(2, '2026-08-10', 1200, 10, false),
        fuel(3, '2026-08-30', 1500, 30),
        fuel(4, '2026-09-25', 2000, 30),
      ], '2026-10-27');
      expect(
        (recaps['2026-08']!.distance, recaps['2026-08']!.efficiency),
        (500, 8),
      );
      final sep = recaps['2026-09']!;
      expect((sep.distance, sep.efficiency, sep.change), (500, 6, -25));
    },
  );

  test('no invented efficiency for partial fills or hour meters', () {
    expect(
      monthlyRecaps([
        fuel(1, '2026-09-01', 1000, 40, false),
        fuel(2, '2026-09-20', 1200, 20, false),
      ], '2026-10-27')['2026-09']!.efficiency,
      isNull,
    );
    expect(
      monthlyRecaps(
        [fuel(1, '2026-09-01', 1000, 40), fuel(2, '2026-09-20', 1200, 20)],
        '2026-10-27',
        unit: 'hours',
      )['2026-09']!.efficiency,
      isNull,
    );
  });

  test('reminder targets are not distance; trip revenue is not spending', () {
    final items = <TimelineItem>[
      ReminderItem(
        const Reminder(
          id: 1,
          vehicleId: 1,
          title: 't',
          description: null,
          attachments: null,
          kind: 'maintenance',
          category: null,
          dueDate: null,
          time: null,
          dueOdometer: 99999,
          frequencyType: 'none',
          frequencyValue: null,
          periodUnit: null,
          periodValue: null,
          repeatCount: null,
          completedCount: 0,
          status: 'pending',
          notified: false,
          lastCompletedAt: null,
          createdAt: '2026-09-01T00:00:00Z',
        ),
      ),
      RouteItem(
        const Route(
          id: 1,
          vehicleId: 1,
          routeType: RouteType.trip,
          originPlaceId: null,
          startDate: '2026-09-03',
          startTime: '10:00',
          startOdometer: 100,
          destPlaceId: null,
          endDate: '2026-09-03',
          endTime: '11:00',
          endOdometer: 150,
          distance: 0,
          total: 1000,
          cargoType: null,
          contractor: null,
          unit: null,
          amount: 0,
          weight: null,
          volume: null,
          freightValue: 0,
          installments: null,
          driverId: null,
          income: 0,
          driverPay: 0,
          reason: null,
          notes: null,
          attachments: null,
          createdAt: '2026-09-03 10:00:00',
        ),
      ),
    ];
    final r = monthlyRecaps(items, '2026-10-27')['2026-09']!;
    expect((r.distance, r.spend, r.income), (50, 0, 0));
  });

  test(
    'miles convert for consumption; decreasing mileage gives no distance',
    () {
      expect(
        monthlyRecaps(
          [fuel(1, '2026-09-01', 1000, 40), fuel(2, '2026-09-20', 1500, 40)],
          '2026-10-27',
          unit: 'mi',
        )['2026-09']!.efficiency,
        closeTo(8 / 1.609344, 1e-9),
      );
      expect(
        monthlyRecaps([
          fuel(1, '2026-09-01', 1500, 40),
          fuel(2, '2026-09-20', 1000, 40),
        ], '2026-10-27')['2026-09']!.distance,
        isNull,
      );
    },
  );
}
