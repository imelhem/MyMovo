// Port of `usageMeterLabel` and `usageMeterLabelWithUnit` in
// legacy-rn/src/utils/format.ts. [unit] is the vehicle's odometer unit
// ('km', 'mi' or 'hours'); null falls back to the app setting.
import '../app/format.dart';
import '../l10n/gen/app_localizations.dart';

/// "Hour meter" for equipment tracked in hours, otherwise "Odometer".
String usageMeterLabel(AppLocalizations l, AppFormat f, String? unit) =>
    (unit ?? f.settings.odometerUnit) == 'hours'
    ? l.commonMeterHourMeter
    : l.commonMeterOdometer;

String usageMeterLabelWithUnit(AppLocalizations l, AppFormat f, String? unit) {
  final suffix = f.odometerUnitSuffix(unit);
  return (unit ?? f.settings.odometerUnit) == 'hours'
      ? l.commonMeterLabelWithUnitHours(suffix)
      : l.commonMeterLabelWithUnit(suffix);
}
