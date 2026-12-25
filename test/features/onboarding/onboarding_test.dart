// Ports legacy-rn/test/integration/onboarding/first-run.test.tsx and
// test/unit/hooks/useOnboarding*.test.tsx, plus the AppGate redirect.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/bootstrap.dart';
import 'package:mymovo/app/onboarding.dart';
import 'package:mymovo/app/providers.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/features/onboarding/welcome_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/form_helpers.dart';
import '../../support/pump_app.dart';

Finder text(String s) => find.text(s, findRichText: true);

String location(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).last))
        .routerDelegate
        .currentConfiguration
        .last
        .matchedLocation;

Future<List<Vehicle>> vehicles(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => VehicleRepository(db).all()))!;

Future<String?> flag() async => (await SharedPreferences.getInstance())
    .getString(PrefKeys.onboardingCompleted);

Future<void> tapText(WidgetTester tester, String s) =>
    tapVisible(tester, text(s).last);

Future<AppDatabase> freshInstall(WidgetTester tester) =>
    pumpMyMovo(tester, onboarded: false);

void main() {
  group('gate', () {
    test('shows onboarding only when not completed and no vehicles', () {
      expect(showOnboarding(completed: false, vehicleCount: 0), isTrue);
      expect(showOnboarding(completed: true, vehicleCount: 0), isFalse);
      expect(showOnboarding(completed: false, vehicleCount: 2), isFalse);
    });

    test('redirects everything outside /onboarding to the welcome', () {
      expect(onboardingRedirect(true, Uri.parse('/')), '/onboarding/welcome');
      expect(
        onboardingRedirect(true, Uri.parse('/widget?vehicleId=1')),
        '/onboarding/welcome',
      );
      expect(onboardingRedirect(true, Uri.parse('/onboarding/vehicle')), null);
      expect(onboardingRedirect(false, Uri.parse('/settings')), null);
    });

    testWidgets('a fresh install opens the welcome screen; deep links wait', (
      tester,
    ) async {
      await freshInstall(tester);
      expect(location(tester), '/onboarding/welcome');
      expect(
        find.textContaining('Welcome to', findRichText: true),
        findsOneWidget,
      );
      GoRouter.of(tester.element(find.byType(Scaffold).last)).go('/settings');
      await drainIo(tester);
      expect(location(tester), '/onboarding/welcome');
    });

    testWidgets('a user with vehicles skips onboarding even without the flag', (
      tester,
    ) async {
      await pumpMyMovo(
        tester,
        onboarded: false,
        seed: (db) =>
            VehicleRepository(db)
                .create(const NewVehicle(make: 'Toyota', model: 'Hilux')),
      );
      expect(location(tester), '/');
    });
  });

  testWidgets('welcome → language → the six-step tour → vehicle setup', (
    tester,
  ) async {
    await freshInstall(tester);
    await tapText(tester, 'Continue');
    expect(location(tester), '/onboarding/language');
    expect(text('Choose your language'), findsOneWidget);
    await tapText(tester, 'Continue');
    expect(location(tester), '/onboarding/features/fuel');
    expect(text('STEP 1 OF 6'), findsOneWidget);
    expect(text('Fuel logs'), findsOneWidget);
    // Step 1 has no Back.
    expect(text('Back'), findsNothing);
    for (var i = 2; i <= 6; i++) {
      await tapText(tester, 'Next');
      expect(text('STEP $i OF 6'), findsOneWidget);
    }
    expect(text('Multiple vehicles'), findsOneWidget);
    await tapText(tester, 'Back');
    expect(text('STEP 5 OF 6'), findsOneWidget);
    await tapText(tester, 'Next');
    await tapText(tester, 'Finish & add vehicle');
    expect(location(tester), '/onboarding/vehicle');
    expect(text('Add your first vehicle'), findsOneWidget);
  });

  testWidgets('skipping the tour goes straight to vehicle setup', (
    tester,
  ) async {
    await freshInstall(tester);
    await tapText(tester, 'Continue');
    await tapText(tester, 'Continue');
    await tapText(tester, 'Skip tour');
    expect(location(tester), '/onboarding/vehicle');
    // Back returns to the language screen under the replaced step.
    await tapText(tester, 'Back');
    expect(location(tester), '/onboarding/language');
  });

  testWidgets('skipping setup on the language screen enters the app', (
    tester,
  ) async {
    await freshInstall(tester);
    await tapText(tester, 'Continue');
    await tapText(tester, 'Skip setup');
    expect(location(tester), '/');
    expect(await flag(), '1');
  });

  testWidgets('skipping vehicle setup completes onboarding without a vehicle', (
    tester,
  ) async {
    final db = await freshInstall(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).last))
        .push('/onboarding/vehicle');
    await drainIo(tester);
    await tapText(tester, 'Skip — add your first car later');
    expect(location(tester), '/');
    expect(await flag(), '1');
    expect(await vehicles(tester, db), isEmpty);
  });

  testWidgets('validates, then creates the first vehicle and completes', (
    tester,
  ) async {
    final db = await freshInstall(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).last))
        .push('/onboarding/vehicle');
    await drainIo(tester);

    await tapText(tester, 'Save & Go');
    expect(text('Make is required.'), findsOneWidget);
    expect(await vehicles(tester, db), isEmpty);
    expect(await flag(), isNull);

    await tester.enterText(field('Make'), 'Toyota');
    await tester.enterText(field('Model'), 'Hilux');
    await tester.enterText(field('Odometer (km)'), '120500');
    await tapVisible(tester, find.bySemanticsLabel('Diesel'));
    await tapText(tester, 'Save & Go');

    final car = (await vehicles(tester, db)).single;
    expect(car.make, 'Toyota');
    expect(car.model, 'Hilux');
    expect(car.fuelType, 'Diesel');
    expect(car.odometer, 120500);
    expect(await flag(), '1');
    expect(location(tester), '/');
  });

  // legacy-rn/test/unit/components/vehicle-fuel-required.test.tsx
  testWidgets('an empty fuel type blocks the first vehicle until chosen', (
    tester,
  ) async {
    final db = await freshInstall(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).last))
        .push('/onboarding/vehicle');
    await drainIo(tester);
    await tester.enterText(field('Make'), 'Test make');
    await tester.enterText(field('Model'), 'Test model');
    await tapText(tester, 'Save & Go');
    const required = 'Select a fuel type before saving this vehicle.';
    expect(text(required), findsOneWidget);
    expect(await vehicles(tester, db), isEmpty);
    await tapVisible(tester, find.bySemanticsLabel('Diesel'));
    await tapVisible(tester, find.bySemanticsLabel('Diesel'));
    expect(text(required), findsNothing);
    await tapText(tester, 'Save & Go');
    expect((await vehicles(tester, db)).single.fuelType, 'Diesel');
  });

  testWidgets('the returning-user welcome finishes into the app', (
    tester,
  ) async {
    await pumpMyMovo(
      tester,
      onboarded: false,
      seed: (db) =>
          VehicleRepository(db)
              .create(const NewVehicle(make: 'Toyota', model: 'Hilux')),
    );
    GoRouter.of(tester.element(find.byType(Scaffold).last))
        .push('/onboarding/welcome');
    await drainIo(tester);
    expect(find.byType(OnboardingWelcomeScreen), findsOneWidget);
    expect(
      find.textContaining('You already have 1 vehicle(s)'),
      findsOneWidget,
    );
    await tapText(tester, 'Finish & enter app');
    expect(location(tester), '/');
    expect(await flag(), '1');
  });

  group('OnboardingController', () {
    Future<ProviderContainer> container(Map<String, Object> values) async {
      SharedPreferences.setMockInitialValues(values);
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(
        overrides: [preferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('reads the persisted flag (legacy key)', () async {
      final c = await container({'vehico_onboarding_completed': '1'});
      expect(c.read(onboardingProvider), isTrue);
    });

    test('completion and reset are shared and persisted', () async {
      final c = await container({});
      expect(c.read(onboardingProvider), isFalse);
      await c.read(onboardingProvider.notifier).markComplete();
      expect(c.read(onboardingProvider), isTrue);
      expect(await flag(), '1');
      await c.read(onboardingProvider.notifier).reset();
      expect(c.read(onboardingProvider), isFalse);
      expect(await flag(), isNull);
    });

    test('refresh re-reads storage', () async {
      final c = await container({});
      await (await SharedPreferences.getInstance()).setString(
        PrefKeys.onboardingCompleted,
        '1',
      );
      c.read(onboardingProvider.notifier).refresh();
      expect(c.read(onboardingProvider), isTrue);
    });
  });
}
