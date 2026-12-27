// Port of legacy-rn/src/app/log-view.tsx: one record, read-only, with its
// attachments and an edit button. Checklist items can be ticked here.
//
// Legacy styled this screen with font names it never loaded
// (IBMPlexSansArabic_*, IBMPlexMono_*), so devices drew it in the system
// font; it uses the app's sans and mono fonts at the same sizes here.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/feather_icons.dart';
import '../../app/format.dart';
import '../../app/ionicons.dart';
import '../../app/mdi_icons.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/js_number.dart';
import '../../data/activity/activity.dart';
import '../../data/checklists/checklists.dart';
import '../../data/db/database.dart' show AppDatabase;
import '../../data/lists/lists.dart';
import '../../data/logs/expenses.dart';
import '../../data/logs/fuel_logs.dart';
import '../../data/logs/incomes.dart';
import '../../data/logs/maintenance.dart';
import '../../data/logs/readings.dart';
import '../../data/logs/routes.dart';
import '../../data/reminders/reminders.dart';
import '../../data/users/users.dart' show UserAction;
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/focus_task.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/attachment_field.dart';
import '../../shared/widgets/record_timeline.dart';
import '../../shared/widgets/tw.dart';
import 'share_record.dart';

/// The fixed-pixel text styles of legacy's `makeDetailStyles`.
TextStyle _style(
  double size,
  FontWeight weight,
  Color color, {
  bool mono = false,
  double? spacing,
  double? height,
}) => TextStyle(
  fontFamily: mono ? monoFont : sansFont,
  fontFamilyFallback: const [arabicFont],
  fontSize: size,
  fontWeight: weight,
  letterSpacing: spacing,
  height: height,
  color: color,
);

class _DetailStyles {
  _DetailStyles(this.p);
  final AppPalette p;

  Color get tint => p.brand.withValues(alpha: 0x26 / 255);

  // App UI design: flat cards rounded 20; the hero on the theme's hero fill.
  BoxDecoration get card =>
      BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22));

  TextStyle get heroTitle => _style(26, FontWeight.w700, p.heroFigure);
  TextStyle get heroDate =>
      _style(14, FontWeight.w500, p.heroFigure, mono: true, spacing: 0.3);
  TextStyle get tileLabel => _style(13, FontWeight.w400, p.heroFigure);
  TextStyle get tileValue => _style(16, FontWeight.w600, p.heroFigure);
  TextStyle get sectionTitle => _style(15, FontWeight.w500, p.foregroundMuted);
  TextStyle get costName => _style(15, FontWeight.w500, p.foreground);
  TextStyle get costAmount =>
      _style(15, FontWeight.w500, p.foreground, mono: true, spacing: 0.3);
  TextStyle get totalLabel => _style(16, FontWeight.w500, p.onAmberFill);
  TextStyle get totalValue =>
      _style(28, FontWeight.w500, p.onAmberFill, mono: true);
  TextStyle get noteText =>
      _style(15, FontWeight.w400, p.foreground, height: 22 / 15);

  Widget circle(double size, Widget child) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: child,
  );

  Widget icon(IconData data, [double size = 15]) =>
      Icon(data, size: size, color: p.brand);

  Widget cardBox(List<Widget> children) => Container(
    padding: const EdgeInsets.all(16),
    decoration: card,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

  Widget title(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(text, style: sectionTitle),
  );

  /// App UI design: a plain label and value, over a hairline. [leading]
  /// is kept for callers; the rows show no icon.
  Widget costRow(Widget leading, String name, String amount, {int lines = 1}) =>
      DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: p.background)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            spacing: 12,
            children: [
              Flexible(
                child: Text(
                  name,
                  maxLines: lines,
                  overflow: TextOverflow.ellipsis,
                  style: costName,
                ),
              ),
              Expanded(
                child: Text(
                  amount,
                  textAlign: TextAlign.end,
                  style: costAmount,
                ),
              ),
            ],
          ),
        ),
      );

  Widget total(String label, String value) => Container(
    margin: const EdgeInsets.only(top: 10),
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
    decoration: BoxDecoration(
      color: p.amberFill,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: totalLabel),
        Text(value, style: totalValue),
      ],
    ),
  );

  /// App UI design: the total leads, on the brand fill, with the kind's
  /// icon at the end and a short line beneath.
  Widget totalHero({
    required IconData icon,
    required String label,
    required String total,
    String? sub,
  }) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: p.brand,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(label, style: _style(15, FontWeight.w500, p.onBrand)),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  total,
                  style: _style(40, FontWeight.w700, p.onBrand, mono: true),
                ),
              ),
              if ((sub ?? '').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    sub!,
                    style: _style(15, FontWeight.w500, p.onBrand, mono: true),
                  ),
                ),
            ],
          ),
        ),
        Icon(icon, size: 30, color: p.onBrand),
      ],
    ),
  );

  Widget hero({
    required Widget icon,
    required String title,
    required String dateLine,
    required List<({Widget icon, String label, String value})> tiles,
  }) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: p.hero,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 14,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: heroTitle,
                  ),
                  Text(dateLine, style: heroDate),
                ],
              ),
            ),
          ],
        ),
        if (tiles.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(
              spacing: 10,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final t in tiles)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.heroChip,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Text(t.label, style: tileLabel),
                          Text(
                            t.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tileValue,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget note(String title, String text) => Container(
    padding: const EdgeInsets.all(16),
    decoration: card,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(spacing: 10, children: [Text(title, style: sectionTitle)]),
        ),
        Text(text, style: noteText),
      ],
    ),
  );
}

String _dateLine(String date, String? time) =>
    date + ((time ?? '').isNotEmpty ? ' · $time' : '');

/// Vehicle, date and odometer as the first rows of the details card.
List<Widget> _vehicleRows(
  _DetailStyles s,
  AppLocalizations l,
  String vehicleName,
  String dateLine,
  String odometer,
) => [
  s.costRow(
    const SizedBox(),
    l.maintenanceLogViewVehicle,
    vehicleName.isEmpty ? '—' : vehicleName,
  ),
  s.costRow(const SizedBox(), l.commonDateTimeDate, dateLine),
  s.costRow(const SizedBox(), l.maintenanceLogViewOdometer, odometer),
];

/// The title, location, driver, payment and description rows legacy shows
/// for expenses and services when any is set.
Widget? _detailsCard(
  _DetailStyles s,
  AppLocalizations l, {
  String? title,
  String? location,
  String? driver,
  String? payment,
  String? description,
}) {
  final rows = [
    if ((title ?? '').isNotEmpty)
      s.costRow(
        s.icon(Ionicons.textOutline),
        l.maintenanceLogViewTitle,
        title!,
      ),
    if ((location ?? '').isNotEmpty)
      s.costRow(
        s.icon(Ionicons.locationOutline),
        l.maintenanceLogViewLocation,
        location!,
      ),
    if ((driver ?? '').isNotEmpty)
      s.costRow(
        s.icon(Ionicons.personOutline),
        l.maintenanceLogViewDriver,
        driver!,
      ),
    if ((payment ?? '').isNotEmpty)
      s.costRow(
        s.icon(Ionicons.cardOutline),
        l.maintenanceLogViewPayment,
        payment!,
      ),
    if ((description ?? '').isNotEmpty)
      s.costRow(
        s.icon(Ionicons.documentTextOutline),
        l.maintenanceLogViewDescription,
        description!,
      ),
  ];
  if (rows.isEmpty) return null;
  return s.cardBox([s.title(l.maintenanceLogViewDetails), ...rows]);
}

List<Widget> _fuelDetails(
  _DetailStyles s,
  AppLocalizations l,
  AppFormat f,
  FuelLog log,
  String vehicleName,
  String? unit,
) {
  final isCharge = log.fuelType == 'Electric';
  final label = fuelTypeLabel(l, log.fuelType);
  final name = [label, log.chargingStation ?? '', log.station ?? ''].firstWhere(
    (v) => v.isNotEmpty,
    orElse: () => l.maintenanceTimelineFuelStop,
  );
  final rows = <Widget>[
    if (isCharge) ...[
      if (log.chargingType case final type?)
        s.costRow(
          s.icon(Ionicons.flashOutline),
          l.maintenanceFuelFormChargingType,
          switch (type) {
            ChargingType.slow => l.maintenanceFuelFormChargingSlow,
            ChargingType.fast => l.maintenanceFuelFormChargingFast,
            ChargingType.rapid => l.maintenanceFuelFormChargingRapid,
            ChargingType.ultraRapid => l.maintenanceFuelFormChargingUltra,
          },
        ),
      if (log.chargingLocation case final loc?)
        s.costRow(
          s.icon(
            loc == ChargingLocation.home
                ? Ionicons.homeOutline
                : Ionicons.businessOutline,
          ),
          l.maintenanceFuelFormChargingLocation,
          loc == ChargingLocation.home
              ? l.maintenanceLogViewLocationHome
              : l.maintenanceLogViewLocationPublic,
        ),
      if (log.chargingKwh case final kwh?)
        s.costRow(
          s.icon(MdiIcons.lightningBolt),
          l.maintenanceLogViewEnergy,
          '${kwh.toStringAsFixed(2)} kWh',
        ),
      if (log.chargingSpeedKw case final kw?)
        s.costRow(
          s.icon(Ionicons.speedometerOutline),
          l.maintenanceLogViewSpeed,
          '${kw.toStringAsFixed(1)} kW',
        ),
      if (log.chargingDurationMin case final min?)
        s.costRow(
          s.icon(Ionicons.timeOutline),
          l.maintenanceLogViewDuration,
          '${jsNumberString(min)} min',
        ),
      if (log.chargingCostPerKwh case final c?)
        s.costRow(
          s.icon(Ionicons.pricetagOutline),
          l.maintenanceLogViewCostPerKwh,
          f.money(c),
        ),
      if ((log.chargingStation ?? '').isNotEmpty)
        s.costRow(
          s.icon(Ionicons.locationOutline),
          l.maintenanceLogViewChargingStation,
          log.chargingStation!,
        ),
      if ((log.chargingNetwork ?? '').isNotEmpty)
        s.costRow(
          s.icon(Ionicons.gitNetworkOutline),
          l.maintenanceFuelFormChargingNetwork,
          log.chargingNetwork!,
        ),
      if (log.batteryCapacityKwh case final b?)
        s.costRow(
          s.icon(MdiIcons.battery),
          l.maintenanceLogViewBatteryCapacity,
          '${b.toStringAsFixed(1)} kWh',
        ),
    ],
    // Legacy shows the stored litres, unconverted, with the litre unit.
    s.costRow(
      s.icon(Ionicons.beakerOutline),
      isCharge ? l.maintenanceLogViewCharging : l.maintenanceLogViewAmount,
      isCharge ? '' : '${log.liters.toStringAsFixed(2)} ${l.commonUnitsLiter}',
    ),
    if (log.pricePerLiter != null && !isCharge)
      s.costRow(
        s.icon(Ionicons.pricetagOutline),
        l.maintenanceLogViewPricePerLiter,
        log.pricePerLiter!.toStringAsFixed(3),
      ),
    if ((log.station ?? '').isNotEmpty)
      s.costRow(
        s.icon(Ionicons.businessOutline),
        l.maintenanceLogViewStation,
        log.station!,
      ),
    if (log.fullTank)
      s.costRow(
        s.icon(Ionicons.checkmarkCircleOutline),
        l.maintenanceLogViewTank,
        l.maintenanceLogViewFull,
      ),
  ];
  final sub = isCharge
      ? (log.chargingKwh != null
            ? '${log.chargingKwh!.toStringAsFixed(1)} kWh'
            : name)
      : [
          '${log.liters.toStringAsFixed(1)} ${l.commonUnitsLiter}',
          if (log.pricePerLiter != null) log.pricePerLiter!.toStringAsFixed(3),
        ].join(' · ');
  return [
    s.totalHero(
      icon: isCharge ? Ionicons.flashOutline : MdiIcons.gasStation,
      label: l.maintenanceLogViewTotalCost,
      total: f.money(log.cost),
      sub: sub,
    ),
    s.cardBox([
      s.title(
        isCharge
            ? l.maintenanceLogViewChargingDetails
            : l.maintenanceLogViewFillupDetails,
      ),
      ..._vehicleRows(
        s,
        l,
        vehicleName,
        _dateLine(log.date, log.time),
        log.odometer != null ? f.km(log.odometer!, unit) : '—',
      ),
      ...rows,
    ]),
    if ((log.notes ?? '').isNotEmpty)
      s.note(l.maintenanceLogViewNotes, log.notes!),
  ];
}

Widget _costSummary(
  _DetailStyles s,
  AppLocalizations l,
  AppFormat f, {
  required List<Widget> rows,
  required num discount,
  required String total,
}) => s.cardBox([
  s.title(l.maintenanceLogViewCostSummary),
  ...rows,
  if (discount > 0)
    s.costRow(
      s.icon(Ionicons.cutOutline),
      l.maintenanceLogViewDiscount,
      '−${f.money(discount)}',
    ),
]);

List<Widget> _expenseDetails(
  _DetailStyles s,
  AppLocalizations l,
  AppFormat f,
  Expense expense,
  String vehicleName,
  String? unit,
  String? location,
  String? driver,
) {
  final name = formatTypeName(l, expense.categories).ifEmpty(expense.category);
  return [
    s.totalHero(
      icon: Ionicons.receiptOutline,
      label: l.maintenanceLogViewTotalCost,
      total: f.money(expense.amount),
      sub: name,
    ),
    s.cardBox(
      _vehicleRows(
        s,
        l,
        vehicleName,
        _dateLine(expense.date, expense.time),
        expense.odometer != null ? f.km(expense.odometer!, unit) : '—',
      ),
    ),
    _costSummary(
      s,
      l,
      f,
      rows: [
        for (final item in expense.items)
          s.costRow(
            s.icon(Ionicons.pricetagOutline),
            item.category,
            f.money(item.amount),
          ),
      ],
      discount: expense.discount,
      total: f.money(expense.amount),
    ),
    ?_detailsCard(
      s,
      l,
      title: expense.title,
      location: location,
      driver: driver,
      payment: expense.paymentMethod,
      description: expense.description,
    ),
    if ((expense.notes ?? '').isNotEmpty)
      s.note(l.maintenanceLogViewNotes, expense.notes!),
  ];
}

List<Widget> _serviceDetails(
  _DetailStyles s,
  AppLocalizations l,
  AppFormat f,
  MaintenanceRecord service,
  String vehicleName,
  String? unit,
  String? location,
  String? driver,
) {
  final name = formatTypeName(
    l,
    service.serviceTypes,
  ).ifEmpty(service.serviceType);
  return [
    s.totalHero(
      icon: Ionicons.constructOutline,
      label: l.maintenanceLogViewTotalCost,
      total: f.money(service.totalCost),
      sub: name,
    ),
    s.cardBox(
      _vehicleRows(
        s,
        l,
        vehicleName,
        _dateLine(service.date, service.time),
        service.odometer != null ? f.km(service.odometer!, unit) : '—',
      ),
    ),
    _costSummary(
      s,
      l,
      f,
      rows: [
        s.costRow(
          s.icon(
            service.type == MaintenanceKind.preventive
                ? Ionicons.shieldCheckmarkOutline
                : Ionicons.buildOutline,
          ),
          l.maintenanceLogViewNature,
          switch (service.type) {
            MaintenanceKind.preventive =>
              l.maintenanceServiceFormKindPreventive,
            MaintenanceKind.corrective =>
              l.maintenanceServiceFormKindCorrective,
            MaintenanceKind.other => l.maintenanceServiceFormKindOther,
          },
        ),
        for (final item in service.items)
          s.costRow(
            s.icon(Ionicons.buildOutline),
            item.serviceType,
            f.money(item.amount),
          ),
      ],
      discount: service.discount,
      total: f.money(service.totalCost),
    ),
    ?_detailsCard(
      s,
      l,
      title: service.title,
      location: location,
      driver: driver,
      payment: service.paymentMethod,
      description: service.description,
    ),
    if ((service.notes ?? '').isNotEmpty)
      s.note(l.maintenanceLogViewNotes, service.notes!),
  ];
}

List<Widget> _checklistDetails(
  _DetailStyles s,
  AppLocalizations l,
  ChecklistRun run,
  String vehicleName, {
  void Function(int itemId, bool checked)? onToggle,
  bool saving = false,
}) {
  final done = run.items.where((i) => i.checked).length;
  final enabled = onToggle != null && !saving;
  return [
    s.hero(
      icon: s.icon(Ionicons.checkboxOutline, 26),
      title: run.templateName ?? l.maintenanceTimelineChecklist,
      dateLine: _dateLine(run.date, run.time),
      tiles: [
        (
          icon: s.icon(Ionicons.carSport, 16),
          label: l.maintenanceLogViewVehicle,
          value: vehicleName.isEmpty ? '—' : vehicleName,
        ),
        (
          icon: s.icon(FeatherIcons.checkSquare, 16),
          label: l.maintenanceLogViewProgress,
          value: '$done/${run.items.length}',
        ),
      ],
    ),
    s.cardBox([
      s.title(l.maintenanceLogViewItems),
      for (final item in run.items)
        Semantics(
          checked: item.checked,
          enabled: enabled,
          label: item.label,
          child: Pressed(
            opacity: 1,
            onTap: enabled ? () => onToggle(item.id, !item.checked) : null,
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: s.costRow(
                  s.icon(
                    item.checked
                        ? Ionicons.checkmarkCircle
                        : Ionicons.ellipseOutline,
                  ),
                  item.label,
                  '',
                  lines: 2,
                ),
              ),
            ),
          ),
        ),
    ]),
    if ((run.notes ?? '').isNotEmpty)
      s.note(l.maintenanceLogViewNotes, run.notes!),
  ];
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

const _kinds = {
  'fuel',
  'expense',
  'service',
  'checklist',
  'reminder',
  'reading',
  'route',
  'income',
};

class LogViewScreen extends ConsumerStatefulWidget {
  const LogViewScreen({super.key, this.kindParam, this.idParam});

  final String? kindParam;
  final String? idParam;

  @override
  ConsumerState<LogViewScreen> createState() => _LogViewState();
}

class _LogViewState extends ConsumerState<LogViewScreen>
    with FocusTask<LogViewScreen> {
  var _loading = true;
  var _notFound = false;
  var _vehicleName = '';
  String? _unit;
  TimelineItem? _extra;
  var _places = <({int id, String name})>[];
  FuelLog? _fuel;
  Expense? _expense;
  MaintenanceRecord? _service;
  ChecklistRun? _checklist;
  String? _locationName;
  String? _driverName;
  var _savingChecklist = false;

  String? get _kind => widget.kindParam;
  double get _id =>
      widget.idParam == null ? double.nan : jsNumber(widget.idParam!);

  @override
  String get focusPath => '/log-view';

  @override
  void didUpdateWidget(LogViewScreen old) {
    super.didUpdateWidget(old);
    // A deep link to another record reuses this screen.
    if (old.kindParam != widget.kindParam || old.idParam != widget.idParam) {
      refresh();
    }
  }

  @override
  Future<void> load(bool Function() isCurrent) async {
    setState(() {
      _loading = true;
      _notFound = false;
      _fuel = null;
      _expense = null;
      _service = null;
      _checklist = null;
      _extra = null;
      _locationName = null;
      _driverName = null;
    });
    final kind = _kind;
    final idValue = _id;
    if (kind == null || !idValue.isFinite) {
      setState(() {
        _notFound = true;
        _loading = false;
      });
      return;
    }
    final id = idValue.toInt();
    final db = ref.read(databaseProvider);
    final lists = ListRepository(db);
    final places = await lists.items(ListCategory.place);
    final drivers = await lists.items(ListCategory.driver);
    if (!isCurrent()) return;
    String? nameIn(List<ListItem> items, int? id) =>
        id == null ? null : items.where((i) => i.id == id).firstOrNull?.name;

    Future<void> vehicleOf(int vehicleId) async {
      final vehicle = await VehicleRepository(db).byId(vehicleId);
      if (!isCurrent() || vehicle == null) return;
      setState(() {
        _vehicleName = vehicle.displayName;
        _unit = vehicle.odometerUnit.name;
      });
    }

    var notFound = false;
    switch (kind) {
      case 'fuel':
        final log = await FuelLogRepository(db).byId(id);
        if (!isCurrent()) return;
        if (log == null) {
          notFound = true;
        } else {
          setState(() => _fuel = log);
          await vehicleOf(log.vehicleId);
        }
      case 'expense':
        final record = await ExpenseRepository(db).byId(id);
        if (!isCurrent()) return;
        if (record == null) {
          notFound = true;
        } else {
          setState(() {
            _expense = record;
            _locationName = nameIn(places, record.locationId);
            _driverName = nameIn(drivers, record.driverId);
          });
          await vehicleOf(record.vehicleId);
        }
      case 'service':
        final record = await MaintenanceRepository(db).byId(id);
        if (!isCurrent()) return;
        if (record == null) {
          notFound = true;
        } else {
          setState(() {
            _service = record;
            _locationName = nameIn(places, record.locationId);
            _driverName = nameIn(drivers, record.driverId);
          });
          await vehicleOf(record.vehicleId);
        }
      case 'checklist':
        final run = await ChecklistRepository(db).runById(id);
        if (!isCurrent()) return;
        if (run == null) {
          notFound = true;
        } else {
          setState(() => _checklist = run);
          await vehicleOf(run.vehicleId);
        }
      case 'reminder' || 'reading' || 'route' || 'income':
        final item = await _loadExtra(db, kind, id);
        if (!isCurrent()) return;
        if (item == null) {
          notFound = true;
        } else {
          setState(() {
            _extra = item;
            _places = [for (final p in places) (id: p.id, name: p.name)];
            _driverName = nameIn(drivers, item.driverId);
          });
          await vehicleOf(switch (item) {
            ReminderItem(:final reminder) => reminder.vehicleId,
            ReadingItem(:final reading) => reading.vehicleId,
            RouteItem(:final route) => route.vehicleId,
            IncomeItem(:final income) => income.vehicleId,
            _ => -1,
          });
        }
      default:
        notFound = !_kinds.contains(kind);
    }
    if (!isCurrent()) return;
    setState(() {
      _notFound = notFound;
      _loading = false;
    });
  }

  Future<TimelineItem?> _loadExtra(AppDatabase db, String kind, int id) async =>
      switch (kind) {
        'reminder' => switch (await ReminderRepository(db).byId(id)) {
          final r? => ReminderItem(r),
          null => null,
        },
        'reading' => switch (await ReadingRepository(db).byId(id)) {
          final r? => ReadingItem(r),
          null => null,
        },
        'route' => switch (await RouteRepository(db).byId(id)) {
          final r? => RouteItem(r),
          null => null,
        },
        _ => switch (await IncomeRepository(db).byId(id)) {
          final r? => IncomeItem(r),
          null => null,
        },
      };

  Future<void> _toggleChecklistItem(int itemId, bool checked) async {
    final run = _checklist;
    if (!ref.read(sessionProvider).can(UserAction.edit) ||
        _savingChecklist ||
        run == null ||
        !run.items.any((i) => i.id == itemId)) {
      return;
    }
    setState(() => _savingChecklist = true);
    try {
      await ChecklistRepository(ref.read(databaseProvider))
          .setRunItemChecked(itemId, checked);
      if (mounted) {
        setState(() => _checklist = run.withItemChecked(itemId, checked));
      }
    } catch (_) {
      if (mounted) {
        await showAlert(
          context,
          AppLocalizations.of(context).commonListSelectSaveFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _savingChecklist = false);
    }
  }

  bool _sharing = false;

  /// What the header's share button shares (Pro), if this record has one.
  (ShareRecordKind, int)? get _shareable => switch (_extra) {
    IncomeItem(:final income) => (ShareRecordKind.income, income.id),
    _ when _expense != null => (ShareRecordKind.expense, _expense!.id),
    _ when _fuel != null => (ShareRecordKind.fuel, _fuel!.id),
    _ when _service != null => (ShareRecordKind.service, _service!.id),
    _ => null,
  };

  Future<void> _shareRecord() async {
    final target = _shareable;
    if (target == null || _sharing) return;
    _sharing = true;
    try {
      await shareSavedRecord(context, ref, target.$1, target.$2);
    } finally {
      _sharing = false;
    }
  }

  // Legacy `router.back()`; a cold deep link has nothing beneath, so it
  // goes home instead of throwing.
  void _back() => context.canPop() ? context.popOrHome() : context.go('/');

  void _openEdit() {
    final location = switch (_kind) {
      'fuel' when _fuel != null => '/fuel-log-form?id=${_fuel!.id}',
      'expense' when _expense != null => '/expense-form?id=${_expense!.id}',
      'service' when _service != null => '/maintenance-form?id=${_service!.id}',
      _ when _extra != null => _extra!.editLocation,
      'checklist' when _checklist != null =>
        '/checklist-run?runId=${_checklist!.id}',
      _ => null,
    };
    if (location != null) context.openLegacy(location);
  }

  String _title(AppLocalizations l) {
    final extra = _extra;
    if (extra != null) {
      return switch (extra) {
        ReminderItem(:final reminder) => reminder.title,
        IncomeItem(:final income) => income.source,
        _ => recordTypeLabel(l, extra.kind),
      };
    }
    return switch (_kind) {
      'fuel' =>
        _fuel?.fuelType ?? _fuel?.station ?? l.maintenanceTimelineFuelStop,
      'expense' => formatTypeName(
        l,
        _expense?.categories ?? const [],
      ).ifEmpty(_expense?.category ?? ''),
      'service' => formatTypeName(
        l,
        _service?.serviceTypes ?? const [],
      ).ifEmpty(_service?.serviceType ?? ''),
      _ => _checklist?.templateName ?? l.maintenanceTimelineChecklist,
    };
  }

  List<String> get _attachments {
    final raw = switch (_extra) {
      ReminderItem(:final reminder) => reminder.attachments,
      ReadingItem(:final reading) => reading.attachments,
      RouteItem(:final route) => route.attachments,
      IncomeItem(:final income) => income.attachments,
      _ => switch (_kind) {
        'expense' => _expense?.attachments,
        'service' => _service?.attachments,
        'fuel' => _fuel?.attachments,
        _ => _checklist?.attachments,
      },
    };
    return parseAttachments(raw);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final service = _kind == 'service';
    Widget round(
      IconData icon,
      double size,
      Color color,
      String label,
      VoidCallback onTap,
    ) => Pressed(
      opacity: 0.7,
      semanticLabel: label,
      onTap: onTap,
      child: Container(
        width: sp(10),
        height: sp(10),
        decoration: BoxDecoration(
          color: p.backgroundElevated,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: size, color: color),
      ),
    );
    final titleStyle = tw(TwSize.xl, TwWeight.bold, p.foreground);
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(2)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: service
                    ? [
                        round(
                          rtl ? Ionicons.chevronForward : Ionicons.chevronBack,
                          22,
                          p.foreground,
                          l.commonBack,
                          _back,
                        ),
                        Semantics(
                          header: true,
                          child: Text(
                            l.maintenanceLogViewService,
                            style: titleStyle,
                          ),
                        ),
                        Row(
                          spacing: sp(2),
                          children: [
                            if (_shareable case (final kind, _))
                              round(
                                Ionicons.shareOutline,
                                20,
                                p.brand,
                                shareRecordLabel(l, kind),
                                _shareRecord,
                              ),
                            round(
                              FeatherIcons.edit2,
                              18,
                              p.brand,
                              l.maintenanceLogViewEditService,
                              _openEdit,
                            ),
                          ],
                        ),
                      ]
                    : [
                        Flexible(
                          child: Semantics(
                            header: true,
                            child: Text(
                              _loading ? l.maintenanceLogViewRecord : _title(l),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: titleStyle,
                            ),
                          ),
                        ),
                        Row(
                          spacing: sp(2),
                          children: [
                            if (_shareable case (final kind, _))
                              round(
                                Ionicons.shareOutline,
                                20,
                                p.brand,
                                shareRecordLabel(l, kind),
                                _shareRecord,
                              ),
                            round(
                              Ionicons.close,
                              22,
                              p.foreground,
                              l.commonClose,
                              _back,
                            ),
                          ],
                        ),
                      ],
              ),
            ),
            Expanded(
              child: _loading
                  ? Center(child: CircularProgressIndicator(color: p.brand))
                  : _notFound
                  ? Padding(
                      padding: EdgeInsets.symmetric(horizontal: sp(8)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: sp(2),
                        children: [
                          Text(
                            l.maintenanceLogViewNotFound,
                            style: tw(
                              TwSize.lg,
                              TwWeight.semibold,
                              p.foreground,
                            ),
                          ),
                          Text(
                            l.maintenanceLogViewNotFoundHint,
                            textAlign: TextAlign.center,
                            style: tw(
                              TwSize.sm,
                              TwWeight.regular,
                              p.foregroundMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  : _content(p, l),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(AppPalette p, AppLocalizations l) {
    final f = ref.watch(appFormatProvider);
    final s = _DetailStyles(p);
    final canEdit = ref.watch(
      sessionProvider.select((x) => x.can(UserAction.edit)),
    );
    final attachments = _attachments;
    final extra = _extra;
    final details = <Widget>[
      if (extra != null)
        // App UI design: what and when on the hero fill, the facts beneath.
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.hero,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(recordTypeLabel(l, extra.kind), style: s.heroTitle),
              if (_vehicleName.isNotEmpty)
                Text(
                  _vehicleName,
                  style: tw(TwSize.base, TwWeight.regular, p.heroFigure),
                ),
              Text(extra.dateTime, style: s.heroDate),
            ],
          ),
        ),
      if (_extra case final extra?)
        Container(
          padding: EdgeInsets.all(sp(4)),
          decoration: s.card,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: sp(3),
            children: [
              ...extraActivityDetailRows(
                l,
                f,
                extra,
                _unit,
                places: _places,
                driverName: _driverName,
              ),
            ],
          ),
        )
      else if (_fuel case final fuel?)
        ..._fuelDetails(s, l, f, fuel, _vehicleName, _unit)
      else if (_expense case final expense?)
        ..._expenseDetails(
          s,
          l,
          f,
          expense,
          _vehicleName,
          _unit,
          _locationName,
          _driverName,
        )
      else if (_checklist case final run?)
        ..._checklistDetails(
          s,
          l,
          run,
          _vehicleName,
          onToggle: canEdit
              ? (id, checked) => _toggleChecklistItem(id, checked)
              : null,
          saving: _savingChecklist,
        )
      else if (_service case final service?)
        ..._serviceDetails(
          s,
          l,
          f,
          service,
          _vehicleName,
          _unit,
          _locationName,
          _driverName,
        ),
      if (attachments.isNotEmpty)
        Container(
          padding: EdgeInsets.all(sp(4)),
          decoration: BoxDecoration(
            color: p.card,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(radius2xl),
          ),
          child: AttachmentField(
            value: attachments,
            readOnly: true,
            label: l.maintenanceLogViewAttachments(attachments.length),
          ),
        ),
      if (_kind != 'service')
        Pressed(
          opacity: 0.9,
          onTap: _openEdit,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: sp(4)),
            decoration: BoxDecoration(
              color: p.brand,
              borderRadius: BorderRadius.circular(radius2xl),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: sp(2),
              children: [
                Icon(Ionicons.createOutline, size: 18, color: p.onBrand),
                Text(
                  l.maintenanceLogViewEdit,
                  style: tw(TwSize.base, TwWeight.semibold, p.onBrand),
                ),
              ],
            ),
          ),
        ),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        for (var i = 0; i < details.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
            child: details[i],
          ),
      ],
    );
  }
}
