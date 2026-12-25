// The translated helpers of legacy-rn/src/utils/format.ts: fuelTypeLabel,
// formatTypeName, usageMeterLabel and usageMeterLabelWithUnit.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/app/format.dart';
import 'package:mymovo/data/settings/app_settings.dart';
import 'package:mymovo/l10n/gen/app_localizations.dart';
import 'package:mymovo/shared/labels.dart';
import 'package:mymovo/shared/meter_labels.dart';

void main() {
  AppLocalizations l(String lang) => lookupAppLocalizations(Locale(lang));
  AppFormat f([Map<String, String> rows = const {}]) =>
      AppFormat(AppSettings.fromRows(rows), 'en');

  test('fuelTypeLabel translates known types and keeps custom ones', () {
    expect(fuelTypeLabel(l('en'), null), '');
    expect(fuelTypeLabel(l('en'), '  '), '');
    expect(fuelTypeLabel(l('ar'), ' Diesel '), 'ديزل');
    expect(fuelTypeLabel(l('ar'), 'Biofuel'), 'Biofuel');
  });

  test('formatTypeName names the first type and counts the rest', () {
    expect(formatTypeName(l('en'), []), '');
    expect(formatTypeName(l('en'), [' ', 'Car wash ']), 'Car wash');
    expect(
      formatTypeName(l('en'), ['Car wash', 'Tolls']),
      'Car wash + 1 other',
    );
    expect(
      formatTypeName(l('en'), ['Car wash', 'Tolls', 'Parking']),
      'Car wash + 2 others',
    );
    // Plural forms come from the language, as i18next did.
    expect(formatTypeName(l('ar'), ['A', 'B', 'C']), 'A + آخران');
    expect(formatTypeName(l('ru'), ['A', 'B', 'C']), 'A + 2 других');
  });

  test('usage meter labels follow the vehicle unit, else the setting', () {
    expect(usageMeterLabel(l('en'), f(), 'km'), 'Odometer');
    expect(usageMeterLabel(l('en'), f(), 'hours'), 'Hour meter');
    expect(
      usageMeterLabel(l('en'), f({'odometerUnit': 'hours'}), null),
      'Hour meter',
    );
    expect(usageMeterLabelWithUnit(l('en'), f(), 'mi'), 'Odometer (mi)');
    expect(usageMeterLabelWithUnit(l('en'), f(), 'hours'), 'Hour meter (hrs)');
    expect(usageMeterLabelWithUnit(l('ar'), f(), null), 'العداد (km)');
  });
}
