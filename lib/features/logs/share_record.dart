// Flutter-only (Pro, owner request 2026-12-27): share a saved expense or
// income as text through the share sheet, for Milleem or any other app. Used
// by the record view and by the expense and income edit forms, which is where
// the Expenses and Incomes lists open a record.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/platform/purchases/provider.dart';
import '../../core/utils/device_media.dart';
import '../../data/lists/lists.dart';
import '../../data/logs/expenses.dart';
import '../../data/logs/fuel_logs.dart';
import '../../data/logs/incomes.dart';
import '../../data/logs/maintenance.dart';
import '../../data/vehicles/vehicles.dart';
import '../../domain/share/expense_share.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/labels.dart';
import '../../shared/log_form/form_chrome.dart';
import '../../shared/widgets/tw.dart';

/// Fuel fill-ups (and charges) and services share as expenses ("Paid …");
/// incomes as "Received …".
enum ShareRecordKind { expense, fuel, service, income }

/// Shares the saved record [id] (not a form's unsaved edits). Without Pro,
/// where purchases are supported, it opens the paywall instead, as Backup
/// does. Returns quietly if the record is gone.
Future<void> shareSavedRecord(
  BuildContext context,
  WidgetRef ref,
  ShareRecordKind kind,
  int id,
) async {
  final purchases = ref.read(purchasesProvider);
  if (purchases.supported && (!purchases.ready || !purchases.hasPro)) {
    context.push('/pro');
    return;
  }
  final l = AppLocalizations.of(context);
  final f = ref.read(appFormatProvider);
  final settings = ref.read(settingsProvider);
  final media = ref.read(deviceMediaProvider);
  final db = ref.read(databaseProvider);
  final code = settings.currency == 'custom'
      ? settings.customCurrencyCode
      : settings.currency;

  if (kind == ShareRecordKind.fuel) {
    final fuel = await FuelLogRepository(db).byId(id);
    if (fuel == null) return;
    final vehicle = await VehicleRepository(db).byId(fuel.vehicleId);
    if (!context.mounted) return;
    return _send(context, media, l, _fuelText(l, f, code, fuel, vehicle));
  }

  final _Record? record = switch (kind) {
    ShareRecordKind.expense => switch (await ExpenseRepository(db).byId(id)) {
      final e? => (
        income: false,
        category: formatTypeName(l, e.categories).orElse(e.category),
        amount: e.amount,
        date: e.date,
        time: e.time,
        title: e.title,
        items: e.items,
        discount: e.discount,
        vehicleId: e.vehicleId,
        odometer: e.odometer,
        locationId: e.locationId,
        driverId: e.driverId,
        payment: e.paymentMethod,
        description: e.description,
        notes: e.notes,
      ),
      null => null,
    },
    ShareRecordKind.service => switch (await MaintenanceRepository(db)
        .byId(id)) {
      final m? => (
        income: false,
        category: formatTypeName(l, m.serviceTypes).orElse(m.serviceType),
        amount: m.totalCost,
        date: m.date,
        time: m.time,
        title: m.title,
        items: [
          for (final i in m.items) (category: i.serviceType, amount: i.amount),
        ],
        discount: m.discount,
        vehicleId: m.vehicleId,
        odometer: m.odometer,
        locationId: m.locationId,
        driverId: m.driverId,
        payment: m.paymentMethod,
        description: m.description,
        notes: m.notes,
      ),
      null => null,
    },
    _ => switch (await IncomeRepository(db).byId(id)) {
      final i? => (
        income: true,
        category: i.source.orElse(l.maintenanceRecordTypesIncome),
        amount: i.amount,
        date: i.date,
        time: i.time,
        title: null,
        items: const <({String category, num amount})>[],
        discount: 0,
        vehicleId: i.vehicleId,
        odometer: i.odometer,
        locationId: null,
        driverId: i.driverId,
        payment: i.paymentMethod,
        description: i.description,
        notes: i.notes,
      ),
      null => null,
    },
  };
  if (record == null) return;
  final lists = ListRepository(db);
  String? nameIn(List<ListItem> items, int? id) =>
      id == null ? null : items.where((i) => i.id == id).firstOrNull?.name;
  final drivers = record.driverId != null
      ? await lists.items(ListCategory.driver)
      : const <ListItem>[];
  final places = record.locationId != null
      ? await lists.items(ListCategory.place)
      : const <ListItem>[];
  final vehicle = await VehicleRepository(db).byId(record.vehicleId);
  if (!context.mounted) return;

  final text = recordShareText(
    income: record.income,
    labels: _labels(l),
    sentences: _sentences(l),
    category: record.category,
    amount: record.amount,
    currencyCode: code,
    money: f.money,
    date: record.date,
    time: record.time,
    title: record.title,
    items: record.items,
    discount: record.discount,
    vehicle: vehicle?.displayName,
    odometer: record.odometer != null
        ? f.km(record.odometer!, vehicle?.odometerUnit.name)
        : null,
    location: nameIn(places, record.locationId),
    driver: nameIn(drivers, record.driverId),
    payment: record.payment,
    description: record.description,
    notes: record.notes,
  );
  return _send(context, media, l, (text, record.category));
}

/// What an expense, service or income shares, whichever table it is from.
typedef _Record = ({
  bool income,
  String category,
  num amount,
  String date,
  String? time,
  String? title,
  List<({String category, num amount})> items,
  num discount,
  int vehicleId,
  num? odometer,
  int? locationId,
  int? driverId,
  String? payment,
  String? description,
  String? notes,
});

extension on String {
  String orElse(String other) => isEmpty ? other : this;
}

Future<void> _send(
  BuildContext context,
  DeviceMedia media,
  AppLocalizations l,
  (String, String) share,
) async {
  final (text, title) = share;
  try {
    await media.shareText(text, title: title);
  } catch (_) {
    if (context.mounted) await showAlert(context, l.logViewShareFailed);
  }
}

ShareLabels _labels(AppLocalizations l) => (
  total: l.maintenanceLogViewTotalCost,
  date: l.commonDateTimeDate,
  vehicle: l.maintenanceLogViewVehicle,
  odometer: l.maintenanceLogViewOdometer,
  location: l.maintenanceLogViewLocation,
  driver: l.maintenanceLogViewDriver,
  payment: l.maintenanceLogViewPayment,
  description: l.maintenanceLogViewDescription,
  notes: l.maintenanceLogViewNotes,
  discount: l.maintenanceLogViewDiscount,
);

ShareSentences _sentences(AppLocalizations l) => (
  paidAt: l.shareExpensePaidAt,
  paid: l.shareExpensePaid,
  received: l.shareIncomeReceived,
);

/// A fill-up or charge: category Fuel or Charging, the station as where,
/// fuel type, quantity and price below.
(String, String) _fuelText(
  AppLocalizations l,
  AppFormat f,
  String code,
  FuelLog log,
  Vehicle? vehicle,
) {
  final isCharge = log.fuelType == 'Electric';
  final category = isCharge
      ? l.maintenanceLogViewCharging
      : l.maintenanceRecordTypesFuel;
  final station = isCharge ? log.chargingStation : log.station;
  final type = fuelTypeLabel(l, log.fuelType);
  final text = recordShareText(
    income: false,
    labels: _labels(l),
    sentences: _sentences(l),
    category: category,
    amount: log.cost,
    currencyCode: code,
    money: f.money,
    date: log.date,
    time: log.time,
    extra: [
      if (!isCharge && type.isNotEmpty) '${l.vehiclesFormFuelType}: $type',
      if (isCharge && log.chargingKwh != null)
        '${l.maintenanceLogViewEnergy}: ${f.decimal(log.chargingKwh!)} kWh',
      if (!isCharge && log.liters > 0)
        '${l.maintenanceLogViewAmount}: ${f.decimal(log.liters)} ${l.commonUnitsLiter}',
      if (!isCharge && (log.pricePerLiter ?? 0) > 0)
        '${l.maintenanceLogViewPricePerLiter}: ${f.price(log.pricePerLiter!)}',
    ],
    vehicle: vehicle?.displayName,
    odometer: log.odometer != null
        ? f.km(log.odometer!, vehicle?.odometerUnit.name)
        : null,
    location: station,
    notes: log.notes,
  );
  return (text, category);
}

/// The forms' 44px header button (beside Close) that shares the saved record.
class ShareRecordButton extends ConsumerStatefulWidget {
  const ShareRecordButton({super.key, required this.kind, required this.id});

  final ShareRecordKind kind;
  final int id;

  @override
  ConsumerState<ShareRecordButton> createState() => _ShareRecordButtonState();
}

class _ShareRecordButtonState extends ConsumerState<ShareRecordButton> {
  bool _busy = false;

  Future<void> _share() async {
    if (_busy) return;
    _busy = true;
    try {
      await shareSavedRecord(context, ref, widget.kind, widget.id);
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Pressed(
      opacity: 0.7,
      semanticLabel: shareRecordLabel(l, widget.kind),
      onTap: _share,
      child: Container(
        width: 44,
        height: 44,
        decoration: formCloseDecoration(p),
        child: Icon(Ionicons.shareOutline, size: 20, color: p.brand),
      ),
    );
  }
}

/// The share button's screen-reader label.
String shareRecordLabel(AppLocalizations l, ShareRecordKind kind) =>
    switch (kind) {
      ShareRecordKind.expense => l.logViewShareExpense,
      ShareRecordKind.fuel => l.logViewShareFuel,
      ShareRecordKind.service => l.logViewShareService,
      ShareRecordKind.income => l.logViewShareIncome,
    };
