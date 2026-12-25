// Translated labels legacy builds with dynamic i18next keys
// (`maintenance.recordTypes.${kind}`, `vehicles:fuelTypeOption.${value}`).
import '../app/format.dart';
import '../data/activity/activity.dart';
import '../data/activity/record_search.dart';
import '../data/lists/lists.dart';
import '../data/users/users.dart';
import '../l10n/gen/app_localizations.dart';

String recordTypeLabel(AppLocalizations l, ActivityKind kind) => switch (kind) {
  ActivityKind.fuel => l.maintenanceRecordTypesFuel,
  ActivityKind.expense => l.maintenanceRecordTypesExpense,
  ActivityKind.service => l.maintenanceRecordTypesService,
  ActivityKind.reminder => l.maintenanceRecordTypesReminder,
  ActivityKind.reading => l.maintenanceRecordTypesReading,
  ActivityKind.route => l.maintenanceRecordTypesRoute,
  ActivityKind.checklist => l.maintenanceRecordTypesChecklist,
  ActivityKind.income => l.maintenanceRecordTypesIncome,
};

/// Legacy `t('maintenance.activityStatus.${status}')`; i18next shows the
/// key path for an unknown status.
String activityStatusLabel(AppLocalizations l, String status) =>
    switch (status) {
      'done' => l.maintenanceActivityStatusDone,
      'overdue' => l.maintenanceActivityStatusOverdue,
      'pending' => l.maintenanceActivityStatusPending,
      _ => 'maintenance.activityStatus.$status',
    };

/// Legacy `fuelTypeLabel`: translated when known, else the stored value.
String fuelTypeLabel(AppLocalizations l, String? fuelType) {
  final v = fuelType?.trim() ?? '';
  return switch (v) {
    '' => '',
    'CNG' => l.vehiclesFuelTypeOptionCNG,
    'DEF' => l.vehiclesFuelTypeOptionDEF,
    'Diesel' => l.vehiclesFuelTypeOptionDiesel,
    'Electric' => l.vehiclesFuelTypeOptionElectric,
    'Gasoline' => l.vehiclesFuelTypeOptionGasoline,
    'Hybrid' => l.vehiclesFuelTypeOptionHybrid,
    'Hybrid Diesel' => l.vehiclesFuelTypeOptionHybridDiesel,
    'Hybrid Gasoline' => l.vehiclesFuelTypeOptionHybridGasoline,
    'Hydrogen' => l.vehiclesFuelTypeOptionHydrogen,
    'LPG' => l.vehiclesFuelTypeOptionLPG,
    _ => v,
  };
}

/// Legacy `formatTypeName`: "Car wash", "Car wash + 1 other", ...
String formatTypeName(AppLocalizations l, Iterable<String> types) {
  final clean = [
    for (final t in types)
      if (t.trim().isNotEmpty) t.trim(),
  ];
  if (clean.isEmpty) return '';
  if (clean.length == 1) return clean.single;
  return l.commonTypeNameOthers(clean.length - 1, clean.first);
}

/// Legacy `t(`vehicles.type.${type}`, { defaultValue: type })`.
String vehicleTypeLabel(AppLocalizations l, String type) => switch (type) {
  'Car' => l.vehiclesTypeCar,
  'Motorcycle' => l.vehiclesTypeMotorcycle,
  'Bus' => l.vehiclesTypeBus,
  'Truck' => l.vehiclesTypeTruck,
  'Airplane' => l.vehiclesTypeAirplane,
  'Boat' => l.vehiclesTypeBoat,
  'Tractor' => l.vehiclesTypeTractor,
  'Generator' => l.vehiclesTypeGenerator,
  'Other' => l.vehiclesTypeOther,
  _ => type,
};

/// The labels and fill-unit conversions [matchesTimelineItem] searches.
RecordSearchLabels recordSearchLabels(AppLocalizations l, AppFormat f) =>
    RecordSearchLabels(
      kind: (kind) => recordTypeLabel(l, kind),
      fuelType: (fuelType) => fuelTypeLabel(l, fuelType),
      convertLiters: f.convertLiters,
      pricePerFillUnit: f.pricePerFillUnit,
    );

/// Legacy `LIST_CATEGORIES` labels, the i18next `defaultValue` for the two
/// categories no locale translates.
const _listCategoryFallbacks = {
  ListCategory.chargingNetwork: 'Charging networks',
  ListCategory.incomeSource: 'Income sources',
};

/// Legacy `t('maintenance.manageData.categories.${category}')`, or null
/// where no locale has the key (the caller supplies legacy's fallback).
String? listCategoryLabel(AppLocalizations l, ListCategory c) => switch (c) {
  ListCategory.fuelType => l.maintenanceManageDataCategoriesFuelType,
  ListCategory.gasStation => l.maintenanceManageDataCategoriesGasStation,
  ListCategory.serviceType => l.maintenanceManageDataCategoriesServiceType,
  ListCategory.expenseCategory =>
    l.maintenanceManageDataCategoriesExpenseCategory,
  ListCategory.paymentMethod => l.maintenanceManageDataCategoriesPaymentMethod,
  ListCategory.place => l.maintenanceManageDataCategoriesPlace,
  ListCategory.driver => l.maintenanceManageDataCategoriesDriver,
  ListCategory.cargoType => l.maintenanceManageDataCategoriesCargoType,
  ListCategory.unit => l.maintenanceManageDataCategoriesUnit,
  ListCategory.reason => l.maintenanceManageDataCategoriesReason,
  ListCategory.chargingNetwork || ListCategory.incomeSource => null,
};

/// The Manage data row label: legacy falls back to the English list name.
String listCategoryRowLabel(AppLocalizations l, ListCategory c) =>
    listCategoryLabel(l, c) ?? _listCategoryFallbacks[c]!;

/// Legacy `maintenance.users.role.${role}`. An unrecognised stored role
/// (null) has no label; legacy showed the raw i18next key.
String userRoleLabel(AppLocalizations l, UserRole? role) => switch (role) {
  UserRole.owner => l.maintenanceUsersRoleOwner,
  UserRole.manager => l.maintenanceUsersRoleManager,
  UserRole.driver => l.maintenanceUsersRoleDriver,
  UserRole.viewer => l.maintenanceUsersRoleViewer,
  null => '',
};
