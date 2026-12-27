// assets/data/currencies.json: complete, consistent, and the legacy eight
// unchanged so stored choices read as before.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/settings/app_settings.dart';
import 'package:mymovo/data/settings/currency_catalog.dart';

void main() {
  final all = CurrencyCatalog.parse(
    File(currencyCatalogAsset).readAsStringSync(),
  );

  test('lists the world\'s currencies, each once, in four languages', () {
    expect(all.length, greaterThan(140));
    final codes = all.map((c) => c.code).toList();
    expect(codes.toSet().length, codes.length);
    for (final c in all) {
      expect(c.code, matches(RegExp(r'^[A-Z]{3}$')));
      expect(c.symbol, isNotEmpty);
      expect(c.names.keys, containsAll(['en', 'ar', 'es', 'ru']));
    }
    expect(codes, containsAll(['SAR', 'AED', 'JOD', 'EGP', 'INR', 'RUB']));
  });

  test('the legacy eight lead, in legacy order, with legacy symbols', () {
    expect(
      {for (final c in all.take(currencies.length)) c.code: c.symbol},
      currencies,
    );
    expect(all.take(currencies.length).map((c) => c.code), currencies.keys);
  });

  test('settings show a catalog currency\'s symbol once loaded', () {
    CurrencyCatalog.use(all);
    expect(CurrencyCatalog.find('INR')?.symbol, '₹');
    expect(CurrencyCatalog.find('JOD')?.decimals, 3);
    final inr = AppSettings.fromRows({'currency': 'INR'});
    expect(inr.currencySymbol, '₹');
    expect(AppSettings.fromRows({'currency': 'EUR'}).currencySymbol, '€');
    expect(AppSettings.fromRows({'currency': 'ZZZ'}).currencySymbol, r'$');
  });
}
