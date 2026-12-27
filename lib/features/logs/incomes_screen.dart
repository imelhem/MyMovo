// Port of legacy-rn/src/app/incomes.tsx: one vehicle's incomes with totals
// and the add action in a footer.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../data/drivers/drivers.dart';
import '../../data/logs/incomes.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/focus_task.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/swipeable_row.dart';
import '../../shared/widgets/tw.dart';

class IncomesScreen extends ConsumerStatefulWidget {
  const IncomesScreen({super.key, this.vehicleParam});
  final String? vehicleParam;

  @override
  ConsumerState<IncomesScreen> createState() => _IncomesState();
}

class _IncomesState extends ConsumerState<IncomesScreen>
    with FocusTask<IncomesScreen> {
  var _vehicles = <Vehicle>[];
  int? _selectedId;
  var _incomes = <Income>[];
  var _drivers = <Driver>[];
  String? _unit;

  /// Legacy keeps its own flag: a vehicle switch shows the spinner too.
  var _busy = true;

  @override
  String get focusPath => '/incomes';

  @override
  Future<void> load(bool Function() isCurrent) async {
    final db = ref.read(databaseProvider);
    final list = await VehicleRepository(db).all();
    final last = await ref.read(settingsRepositoryProvider).lastVehicleId();
    final param = widget.vehicleParam;
    final requested = param != null ? int.tryParse(param) : null;
    final resolved = requested != null && list.any((v) => v.id == requested)
        ? requested
        : last != null && list.any((v) => v.id == last)
        ? last
        : list.firstOrNull?.id;
    final rows = resolved != null
        ? await IncomeRepository(db).list(resolved)
        : <Income>[];
    final drivers = await DriverRepository(db).all();
    if (!isCurrent()) return;
    setState(() {
      _vehicles = list;
      _selectedId = resolved;
      _unit = list
          .where((v) => v.id == resolved)
          .firstOrNull
          ?.odometerUnit
          .name;
      _incomes = rows;
      _drivers = drivers;
      _busy = false;
    });
  }

  Future<void> _selectVehicle(int id) async {
    setState(() {
      _selectedId = id;
      _busy = true;
    });
    ref.read(settingsRepositoryProvider).setLastVehicleId(id);
    final rows = await IncomeRepository(ref.read(databaseProvider)).list(id);
    if (!mounted) return;
    setState(() {
      _incomes = rows;
      _busy = false;
    });
  }

  void _openForm([int? id]) => context.openLegacy(
    id != null
        ? '/income-form?id=$id'
        : _selectedId != null
        ? '/income-form?vehicleId=$_selectedId'
        : '/income-form',
  );

  Future<void> _delete(Income income) async {
    final l = AppLocalizations.of(context);
    final ok = await showAlertButtons<bool>(
      context,
      l.commonDialogDeleteRecordTitle,
      l.commonDialogDeleteRecordMessage(l.maintenanceIncomeTitle),
      [
        AlertButton(l.commonCancel, false, style: AlertButtonStyle.cancel),
        AlertButton(l.commonDelete, true, style: AlertButtonStyle.destructive),
      ],
    );
    if (ok != true) return;
    await IncomeRepository(ref.read(databaseProvider)).delete(income.id);
    if (mounted) setState(() => _incomes.removeWhere((i) => i.id == income.id));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sp(4)),
              child: ScreenHeader(
                title: l.maintenanceIncomeTitle,
                vehicles: _vehicles,
                selectedId: _selectedId,
                onSelectVehicle: _selectVehicle,
                backTo: '/settings',
                actions: [
                  HeaderAddButton(
                    label: l.commonAdd,
                    semanticLabel: l.maintenanceIncomeAdd,
                    onTap: _openForm,
                  ),
                ],
              ),
            ),
            Expanded(
              child: _busy || (loading && _vehicles.isEmpty)
                  ? Center(child: CircularProgressIndicator(color: p.brand))
                  : _list(p, l, f),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(AppPalette p, AppLocalizations l, AppFormat f) {
    final totals = summarizeIncomes(_incomes);
    // App UI design: the totals on the brand fill, above the list.
    final hero = Container(
      padding: EdgeInsets.all(sp(5)),
      decoration: BoxDecoration(
        color: p.brand,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: sp(3),
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.maintenanceIncomeTotalIncome,
                  style: tw(TwSize.base, TwWeight.medium, p.onBrand),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    f.money(totals.total),
                    style: tw(
                      TwSize.x3l,
                      TwWeight.bold,
                      p.onBrand,
                      mono: true,
                    ).copyWith(fontSize: 40),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                l.maintenanceIncomePerTrip,
                style: tw(TwSize.sm, TwWeight.medium, p.onBrand),
              ),
              Text(
                totals.perTrip != null ? f.money(totals.perTrip!) : '—',
                style: tw(TwSize.lg, TwWeight.semibold, p.onBrand, mono: true),
              ),
            ],
          ),
        ],
      ),
    );
    if (_incomes.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          hero,
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sp(8), vertical: sp(24)),
            child: Column(
              spacing: sp(2),
              children: [
                Icon(Ionicons.cash, size: 40, color: p.foregroundMuted),
                Text(
                  l.maintenanceIncomeEmptyTitle,
                  style: tw(TwSize.lg, TwWeight.semibold, p.foreground),
                ),
                Text(
                  l.maintenanceIncomeEmptyHint,
                  textAlign: TextAlign.center,
                  style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
                ),
              ],
            ),
          ),
        ],
      );
    }
    String? driverName(int? id) =>
        id == null ? null : _drivers.where((d) => d.id == id).firstOrNull?.name;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: _incomes.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == 0) return hero;
        final item = _incomes[index - 1];
        final meta = [
          item.source,
          driverName(item.driverId),
          if (item.odometer != null) f.km(item.odometer!, _unit),
          item.date,
        ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
        return SwipeableRow(
          onDelete: () => _delete(item),
          child: Pressed(
            opacity: 0.8,
            onTap: () => _openForm(item.id),
            child: Container(
              padding: EdgeInsets.all(sp(4)),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                spacing: sp(3),
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: p.backgroundElevated,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Ionicons.cashOutline, size: 22, color: p.brand),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: sp(0.5),
                      children: [
                        Text(
                          item.description ?? item.source,
                          style: tw(
                            TwSize.base,
                            TwWeight.bold,
                            p.foreground,
                          ).copyWith(fontSize: 17),
                        ),
                        Text(
                          meta,
                          style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '+${f.money(item.amount)}',
                    style: tw(
                      TwSize.base,
                      TwWeight.semibold,
                      p.foreground,
                      mono: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
