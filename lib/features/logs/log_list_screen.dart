// Port of legacy-rn/src/app/(tabs)/logs/index.tsx and logs/expenses.tsx: one
// vehicle's fuel logs or expenses, switched by the segment control.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../data/activity/dashboard.dart';
import '../../data/logs/expenses.dart';
import '../../data/logs/fuel_logs.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/focus_task.dart';
import '../../shared/widgets/expense_card.dart';
import '../../shared/widgets/fuel_log_card.dart';
import '../../shared/widgets/logs_scaffold.dart';
import '../../shared/widgets/segment_control.dart';
import '../../shared/widgets/swipeable_row.dart';
import '../../shared/widgets/tw.dart';

/// `/logs` (fuel) or `/logs/expenses`.
class LogListScreen extends ConsumerStatefulWidget {
  const LogListScreen({super.key, required this.segment});
  final SegmentValue segment;

  @override
  ConsumerState<LogListScreen> createState() => _LogListState();
}

class _LogListState extends ConsumerState<LogListScreen>
    with FocusTask<LogListScreen> {
  var _vehicles = <Vehicle>[];
  int? _selectedId;
  var _fuelLogs = <FuelLog>[];
  var _expenses = <Expense>[];
  var _loaded = false;

  bool get _fuel => widget.segment == SegmentValue.fuel;

  @override
  String get focusPath => _fuel ? '/logs' : '/logs/expenses';

  @override
  Future<void> load(bool Function() isCurrent) async {
    final db = ref.read(databaseProvider);
    final list = await VehicleRepository(db).all();
    final last = await ref.read(settingsRepositoryProvider).lastVehicleId();
    if (!isCurrent()) return;
    final selected = last != null && list.any((v) => v.id == last)
        ? last
        : list.firstOrNull?.id;
    setState(() {
      _vehicles = list;
      _selectedId = selected;
      _loaded = true;
    });
    if (selected != null) {
      ref.read(settingsRepositoryProvider).setLastVehicleId(selected);
      await _loadRows(selected, isCurrent);
    }
  }

  Future<void> _loadRows(int vehicleId, bool Function() isCurrent) async {
    final db = ref.read(databaseProvider);
    if (_fuel) {
      final rows = await FuelLogRepository(db).list(vehicleId);
      if (isCurrent() && mounted) setState(() => _fuelLogs = rows);
    } else {
      final rows = await ExpenseRepository(db).list(vehicleId);
      if (isCurrent() && mounted) setState(() => _expenses = rows);
    }
  }

  void _selectVehicle(int id) {
    setState(() => _selectedId = id);
    ref.read(settingsRepositoryProvider).setLastVehicleId(id);
    _loadRows(id, () => _selectedId == id);
  }

  void _openForm([int? id]) {
    final form = _fuel ? '/fuel-log-form' : '/expense-form';
    context.openLegacy(
      id != null
          ? '$form?id=$id'
          : _selectedId != null
          ? '$form?vehicleId=$_selectedId'
          : form,
    );
  }

  Future<void> _delete(int id) async {
    final db = ref.read(databaseProvider);
    if (_fuel) {
      await FuelLogRepository(db).delete(id);
      if (mounted) setState(() => _fuelLogs.removeWhere((l) => l.id == id));
    } else {
      await ExpenseRepository(db).delete(id);
      if (mounted) setState(() => _expenses.removeWhere((e) => e.id == id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final unit = _vehicles
        .where((v) => v.id == _selectedId)
        .firstOrNull
        ?.odometerUnit;
    final count = _fuel ? _fuelLogs.length : _expenses.length;
    final hero = _fuel ? _fuelUse(p, l, unit) : null;
    final lead = hero == null ? 0 : 1;
    return LogsScaffold(
      segment: widget.segment,
      onSegmentChanged: (value) {
        if (value == widget.segment) return;
        context.pushReplacement(
          value == SegmentValue.fuel ? '/logs' : '/logs/expenses',
        );
      },
      onAdd: _openForm,
      vehicles: _vehicles,
      selectedVehicleId: _selectedId,
      onVehicleSelect: _selectVehicle,
      child: !_loaded
          ? Center(child: CircularProgressIndicator(color: p.brand))
          // App UI design: the records are rows of one card, split by
          // hairlines (the page shows through a 1px gap).
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
              itemCount: lead + (count == 0 ? 1 : count + 1),
              separatorBuilder: (_, i) =>
                  SizedBox(height: i < lead || i == lead + count - 1 ? 16 : 1),
              itemBuilder: (context, i) {
                if (i < lead) return hero!;
                i -= lead;
                if (count == 0) return _empty(p, l);
                if (i == count) {
                  return Text(
                    l.logsSwipeToDelete,
                    textAlign: TextAlign.center,
                    style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
                  );
                }
                return _row(p, i, count, _item(i, unit));
              },
            ),
    );
  }

  /// App UI design: the latest fuel use, on the hero fill, above the list.
  Widget? _fuelUse(AppPalette p, AppLocalizations l, OdometerUnit? unit) {
    final summary = dashboardEfficiency([
      for (final log in _fuelLogs)
        if (log.chargingKwh == null && log.fuelType != 'Electric') log,
    ], unit: unit?.name ?? 'km');
    final value = summary.latest?.value;
    if (value == null) return null;
    final text = ref.read(appFormatProvider).efficiency(value);
    if (text == '—') return null;
    final space = text.indexOf(' ');
    final number = space < 0 ? text : text.substring(0, space);
    final suffix = space < 0 ? '' : text.substring(space + 1);
    return Container(
      key: const Key('fuel-use'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.hero,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Semantics(
        label: '${l.maintenanceCardEfficiency}: $text',
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                l.maintenanceCardEfficiency,
                style: tw(
                  TwSize.base,
                  TwWeight.regular,
                  p.heroFigure,
                ).copyWith(fontSize: 15),
              ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  spacing: 6,
                  children: [
                    Text(
                      number,
                      style: tw(
                        TwSize.base,
                        TwWeight.medium,
                        p.heroFigure,
                        mono: true,
                      ).copyWith(fontSize: 40, height: 44 / 40),
                    ),
                    Text(
                      suffix,
                      style: tw(TwSize.base, TwWeight.regular, p.heroFigure),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(AppPalette p, int i, int count, Widget child) {
    const r = Radius.circular(20);
    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        top: i == 0 ? r : Radius.zero,
        bottom: i == count - 1 ? r : Radius.zero,
      ),
      child: ColoredBox(color: p.card, child: child),
    );
  }

  Widget _item(int i, OdometerUnit? unit) {
    {
      if (_fuel) {
        final log = _fuelLogs[i];
        return SwipeableRow(
          key: ValueKey(log.id),
          onDelete: () => _delete(log.id),
          child: FuelLogCard(
            log: log,
            unit: unit,
            onTap: () => _openForm(log.id),
          ),
        );
      }
      final expense = _expenses[i];
      return SwipeableRow(
        key: ValueKey(expense.id),
        onDelete: () => _delete(expense.id),
        child: ExpenseCard(
          expense: expense,
          onTap: () => _openForm(expense.id),
        ),
      );
    }
  }

  Widget _empty(AppPalette p, AppLocalizations l) => Padding(
    padding: EdgeInsets.symmetric(horizontal: sp(8), vertical: sp(24)),
    child: Column(
      spacing: sp(2),
      children: [
        Text(
          _fuel ? l.maintenanceEmptyFuelTitle : l.maintenanceEmptyExpensesTitle,
          style: tw(TwSize.lg, TwWeight.semibold, p.foreground),
        ),
        Text(
          _vehicles.isEmpty
              ? l.maintenanceAddVehicleFirst
              : _fuel
              ? l.maintenanceEmptyFuelHint
              : l.maintenanceEmptyExpensesHint,
          textAlign: TextAlign.center,
          style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
        ),
      ],
    ),
  );
}
