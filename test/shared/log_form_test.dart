// Ports legacy-rn/test/unit/hooks/log-submission.test.tsx,
// test/unit/components/log-validation.test.tsx and
// test/unit/components/inactive-vehicle-guard.test.tsx.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/app/format.dart';
import 'package:mymovo/app/session.dart';
import 'package:mymovo/data/db/database.dart' show AppDatabase;
import 'package:mymovo/data/db/open_database.dart';
import 'package:mymovo/data/log_save.dart';
import 'package:mymovo/data/settings/app_settings.dart';
import 'package:mymovo/data/users/users.dart';
import 'package:mymovo/data/validation/log_validation.dart';
import 'package:mymovo/data/vehicles/vehicles.dart';
import 'package:mymovo/shared/log_form/inactive_vehicle_guard.dart';
import 'package:mymovo/shared/log_form/log_submission.dart';
import 'package:mymovo/shared/log_form/log_validator.dart';

import '../support/pump_app.dart';

SessionState sessionAs(UserRole role) => SessionState(
  user: AppUser(
    id: 1,
    name: 'U',
    role: role,
    pin: null,
    isActive: true,
    createdAt: '',
  ),
  lockEnabled: false,
  personalMode: false,
  ready: true,
);

/// A form: its dialogs over a body with a draft field and a Save button.
class _Harness extends StatefulWidget {
  const _Harness({
    required this.validator,
    required this.guard,
    required this.entry,
    required this.onSaved,
  });
  final LogValidator? validator;
  final InactiveVehicleGuard? guard;
  final LogDraft? entry;
  final VoidCallback onSaved;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  final draft = TextEditingController();
  var closed = 0;

  Future<void> save() async {
    if (widget.guard != null && !await widget.guard!.ensureVehicleActive()) {
      return;
    }
    if (widget.validator != null &&
        !await widget.validator!.validate(widget.entry!)) {
      return;
    }
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 600,
    child: Stack(
      children: [
        Column(
          children: [
            TextField(key: const Key('draft'), controller: draft),
            TextButton(onPressed: save, child: const Text('Save test')),
            Text('closed $closed'),
          ],
        ),
        if (widget.validator != null)
          LogValidationDialog(validator: widget.validator!),
        if (widget.guard != null)
          InactiveVehicleDialog(
            guard: widget.guard!,
            onClose: () => setState(() => closed++),
          ),
      ],
    ),
  );
}

void main() {
  group('log submission', () {
    test('blocks a second submission immediately', () {
      final s = LogSubmission(
        editing: false,
        session: () => sessionAs(UserRole.owner),
      );
      expect(s.begin(), isTrue);
      expect(s.begin(), isFalse);
      expect(s.saving, isTrue);
      s.end();
      expect(s.begin(), isTrue);
      s.dispose();
    });

    test(
      'denies a viewer and refuses a commit after the form closes',
      () async {
        final db = openMemoryDatabase();
        addTearDown(db.close);
        final viewer = LogSubmission(
          editing: true,
          session: () => sessionAs(UserRole.viewer),
        );
        expect(viewer.allowed, isFalse);
        expect(viewer.begin(), isFalse);
        final owner = LogSubmission(
          editing: true,
          session: () => sessionAs(UserRole.owner),
        )..dispose();
        var ran = false;
        await expectLater(
          owner.commit(db, () async => ran = true),
          throwsA(isA<LogPermissionDenied>()),
        );
        expect(ran, isFalse);
      },
    );

    test('a role revoked during the save rolls the write back', () async {
      final db = openMemoryDatabase();
      addTearDown(db.close);
      var role = UserRole.owner;
      final s = LogSubmission(editing: false, session: () => sessionAs(role));
      await expectLater(
        s.commit(db, () async {
          await VehicleRepository(db)
              .create(const NewVehicle(make: 'A', model: 'B'));
          role = UserRole.viewer;
        }),
        throwsA(isA<LogPermissionDenied>()),
      );
      expect(await VehicleRepository(db).all(), isEmpty);
    });
  });

  group('log validation', () {
    late AppDatabase db;
    late int vehicleId;
    late LogValidator validator;
    var saved = 0;
    const today = '2026-12-24';

    Future<void> pump(
      WidgetTester tester, {
      LogDraft? entry,
      Future<List<LogDraft>> Function(LogDraft)? loadHistory,
    }) async {
      saved = 0;
      db = await pumpInApp(tester, const SizedBox());
      vehicleId = (await tester.runAsync(
        () =>
            VehicleRepository(db)
                .create(const NewVehicle(make: 'A', model: 'B')),
      ))!.id;
      validator = LogValidator(
        db: db,
        format: () => AppFormat(AppSettings.defaults, 'en'),
        today: () => today,
        loadHistory: loadHistory,
      );
      addTearDown(validator.dispose);
      await pumpInApp(
        tester,
        _Harness(
          validator: validator,
          guard: null,
          entry:
              entry ??
              LogDraft(
                kind: LogKind.income,
                vehicleId: vehicleId,
                date: '2999-01-01',
                amount: 10,
              ),
          onSaved: () => saved++,
        ),
        database: db,
      );
    }

    Future<int> acknowledgements(
      WidgetTester tester,
    ) async => (await tester.runAsync(
      () => db
          .customSelect(
            'SELECT draft_json, record_id FROM log_validation_acknowledgements',
          )
          .get(),
    ))!.length;

    testWidgets(
      'keeps routine validation invisible and saves a valid log without a dialog',
      (tester) async {
        final finish = Completer<List<LogDraft>>();
        await pump(
          tester,
          entry: const LogDraft(
            kind: LogKind.income,
            vehicleId: 1,
            date: '2020-01-01',
            amount: 10,
          ),
          loadHistory: (_) => finish.future,
        );
        await tester.tap(find.text('Save test'));
        await tester.pump();
        expect(find.text('Check before saving'), findsNothing);
        expect(saved, 0);
        finish.complete([]);
        await drainIo(tester);
        expect(saved, 1);
        expect(find.text('Check before saving'), findsNothing);
        expect(await acknowledgements(tester), 0);
      },
    );

    testWidgets(
      'does not save or acknowledge when the user reviews a warning',
      (tester) async {
        await pump(tester);
        await tester.tap(find.text('Save test'));
        await drainIo(tester);
        expect(find.text('Review entry'), findsOneWidget);
        await tester.tap(find.text('Review entry'));
        await drainIo(tester);
        expect(saved, 0);
        expect(await acknowledgements(tester), 0);
      },
    );

    testWidgets(
      'saves once only after explicit acknowledgement and records the draft',
      (tester) async {
        await pump(tester);
        await tester.tap(find.text('Save test'));
        await tester.tap(find.text('Save test'));
        await drainIo(tester);
        await tester.tap(find.text('Save anyway'));
        await drainIo(tester);
        expect(saved, 1);
        final rows = (await tester.runAsync(
          () => db
              .customSelect(
                'SELECT draft_json, record_id FROM log_validation_acknowledgements',
              )
              .get(),
        ))!;
        expect(rows, hasLength(1));
        expect(rows.single.read<int?>('record_id'), isNull);
        expect(rows.single.read<String>('draft_json'), contains('2999-01-01'));
      },
    );

    testWidgets('blocks invalid values without an override button', (
      tester,
    ) async {
      await pump(
        tester,
        entry: const LogDraft(
          kind: LogKind.income,
          vehicleId: 1,
          date: '2999-01-01',
          amount: double.infinity,
        ),
      );
      await tester.tap(find.text('Save test'));
      await drainIo(tester);
      expect(find.text('Correct this entry'), findsOneWidget);
      expect(find.text('Save anyway'), findsNothing);
      expect(saved, 0);
    });

    testWidgets('does not save a form closed while a confirmation is open', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.text('Save test'));
      await drainIo(tester);
      expect(find.text('Review entry'), findsOneWidget);
      validator.dispose();
      await tester.pumpWidget(const SizedBox());
      await drainIo(tester);
      expect(saved, 0);
    });

    testWidgets(
      'shows a recoverable check failure when a validation read stalls',
      (tester) async {
        await pump(
          tester,
          entry: const LogDraft(
            kind: LogKind.income,
            vehicleId: 1,
            date: '2020-01-01',
            amount: 10,
          ),
          loadHistory: (_) => Completer<List<LogDraft>>().future,
        );
        await tester.tap(find.text('Save test'));
        await tester.pump(const Duration(seconds: 30, milliseconds: 1));
        await tester.pump();
        expect(
          find.textContaining('History could not be checked'),
          findsOneWidget,
        );
        await tester.tap(find.text('Review entry'));
        await tester.pumpAndSettle();
        expect(saved, 0);
      },
    );

    test('humanizes missing keys like i18next', () {
      expect(
        humanizeKey('common.logValidation.fields.driverPay'),
        'Driver Pay',
      );
      expect(humanizeKey('error'), 'Error');
    });
  });

  group('inactive vehicle guard', () {
    late AppDatabase db;
    late int vehicleId;
    var saved = 0;

    Future<InactiveVehicleGuard> pump(
      WidgetTester tester, {
      bool adding = true,
      bool delete = false,
    }) async {
      saved = 0;
      db = await pumpInApp(tester, const SizedBox());
      vehicleId = (await tester.runAsync(() async {
        final v = (await VehicleRepository(db)
            .create(const NewVehicle(make: 'A', model: 'B')))!;
        await db.customStatement(
          'UPDATE vehicles SET is_active = 0 WHERE id = ?',
          [v.id],
        );
        if (delete) {
          await db.customStatement('DELETE FROM vehicles WHERE id = ?', [v.id]);
        }
        return v.id;
      }))!;
      final guard = InactiveVehicleGuard(db: db, adding: adding)
        ..watchVehicle(vehicleId);
      addTearDown(guard.dispose);
      await pumpInApp(
        tester,
        _Harness(
          validator: null,
          guard: guard,
          entry: null,
          onSaved: () => saved++,
        ),
        database: db,
      );
      await drainIo(tester);
      return guard;
    }

    Future<bool> isActive(WidgetTester tester) async =>
        (await tester.runAsync(() => VehicleRepository(db).byId(vehicleId)))!
            .isActive;

    testWidgets(
      'blocks a new record until explicit activation and preserves the draft',
      (tester) async {
        await pump(tester);
        expect(find.text('Vehicle is inactive'), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('draft')),
          'Unsaved receipt details',
        );
        await tester.tap(find.text('Save test'), warnIfMissed: false);
        await drainIo(tester);
        expect(saved, 0);
        expect(await isActive(tester), isFalse);
        await tester.tap(find.text('Enable Vehicle'));
        await drainIo(tester);
        expect(await isActive(tester), isTrue);
        expect(find.text('Vehicle is inactive'), findsNothing);
        expect(find.text('Unsaved receipt details'), findsOneWidget);
        await tester.tap(find.text('Save test'));
        await drainIo(tester);
        expect(saved, 1);
      },
    );

    testWidgets(
      'Close leaves the form without activating the vehicle or saving',
      (tester) async {
        await pump(tester);
        await tester.tap(find.text('Close'));
        await tester.pump();
        expect(find.text('closed 1'), findsOneWidget);
        expect(await isActive(tester), isFalse);
        expect(saved, 0);
      },
    );

    testWidgets(
      'keeps historical log editing available for an inactive vehicle',
      (tester) async {
        await pump(tester, adding: false);
        expect(find.text('Vehicle is inactive'), findsNothing);
        await tester.tap(find.text('Save test'));
        await drainIo(tester);
        expect(saved, 1);
        expect(await isActive(tester), isFalse);
      },
    );

    testWidgets(
      'explains a missing vehicle and blocks saving without offering activation',
      (tester) async {
        final guard = await pump(tester, delete: true);
        expect(
          find.text(
            'This vehicle no longer exists. Close this form and select another vehicle.',
          ),
          findsOneWidget,
        );
        expect(find.text('Enable Vehicle'), findsNothing);
        expect(await tester.runAsync(guard.ensureVehicleActive), isFalse);
        expect(saved, 0);
      },
    );
  });
}
