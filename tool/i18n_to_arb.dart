// Converts the legacy i18next JSON (legacy-rn/src/locales/<lang>/<ns>.json)
// into Flutter gen-l10n ARB files (lib/l10n/app_<lang>.arb).
//
//   dart run tool/i18n_to_arb.dart
//
// Mapping rules
// - Legacy key `<ns>.<path.to.key>` becomes a camelCase ARB id, e.g.
//   `vehicles.form.title` -> `vehiclesFormTitle`. The full map is written to
//   tool/i18n_key_map.json so screens can be ported key by key.
// - `{{name}}` / `{{name, formatter}}` becomes `{name}`.
// - i18next CLDR plural suffixes (_zero _one _two _few _many _other) become
//   one ICU message: `{count, plural, zero{..} one{..} ... other{..}}`.
// - English is the template. Keys missing from a locale fall back to English
//   at runtime (gen-l10n behaviour, same as i18next `fallbackLng: 'en'`).
// - Anything that can't be mapped cleanly is listed in tool/i18n_report.md.
//
// Re-run whenever legacy strings change during the migration. Once the
// legacy app is retired, the ARB files become the source of truth and this
// tool is deleted.
import 'dart:convert';
import 'dart:io';

const languages = ['en', 'ar', 'es', 'ru'];
const pluralForms = ['zero', 'one', 'two', 'few', 'many', 'other'];
final pluralSuffix = RegExp(r'^(.*)_(zero|one|two|few|many|other)$');
final interpolation = RegExp(
  r'\{\{\s*([A-Za-z_][A-Za-z0-9_]*)\s*(?:,[^}]*)?\}\}',
);

void main(List<String> args) {
  final root = Directory.current.path;
  final src = Directory('$root/legacy-rn/src/locales');
  if (!src.existsSync()) {
    stderr.writeln('Run from the repo root; ${src.path} not found.');
    exit(1);
  }

  final report = <String>[];
  // lang -> legacyKey -> (form -> text). Non-plural keys use form ''.
  final messages = <String, Map<String, Map<String, String>>>{};

  for (final lang in languages) {
    final byKey = <String, Map<String, String>>{};
    final files =
        Directory('${src.path}/$lang')
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.json'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final ns = file.uri.pathSegments.last.replaceAll('.json', '');
      final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      _flatten(json, ns, (key, value) {
        final m = pluralSuffix.firstMatch(key);
        if (m != null) {
          (byKey[m.group(1)!] ??= {})[m.group(2)!] = value;
        } else {
          (byKey[key] ??= {})[''] = value;
        }
      });
    }
    messages[lang] = byKey;
  }

  final template = messages['en']!;
  final ids = <String, String>{}; // legacyKey -> arb id
  final seen = <String, String>{};
  for (final key in template.keys.toList()..sort()) {
    final id = _arbId(key);
    final clash = seen[id];
    if (clash != null) {
      stderr.writeln('ARB id clash: "$key" and "$clash" both map to $id');
      exit(2);
    }
    seen[id] = key;
    ids[key] = id;
  }

  final flutterOnly = _flutterOnly(root);
  for (final lang in languages) {
    final byKey = messages[lang]!;
    final arb = <String, Object>{'@@locale': lang};
    for (final key in ids.keys) {
      final id = ids[key]!;
      final templateForms = template[key]!;
      final forms = byKey[key];
      if (forms == null) {
        // A flutter-only entry with this id supplies the missing text.
        if (lang != 'en' && flutterOnly[id]?[lang] == null) {
          report.add('- `$lang` missing `$key` (falls back to en)');
        }
        continue;
      }
      final isPlural = templateForms.keys.any((f) => f.isNotEmpty);
      String text;
      if (isPlural) {
        final pluralForms = Map.of(forms)..remove('');
        if (pluralForms.isEmpty) {
          // Locale has a single string where en is plural: use it for every count.
          pluralForms['other'] = forms['']!;
          report.add('- `$lang` `$key`: plain string used as plural `other`');
        }
        if (!pluralForms.containsKey('other')) {
          report.add('- `$lang` `$key`: no `_other` form; skipped');
          continue;
        }
        text = _icuPlural(pluralForms);
      } else {
        final plain = forms[''] ?? forms['other'];
        if (plain == null) {
          report.add(
            '- `$lang` `$key`: plural in $lang but not in en; skipped',
          );
          continue;
        }
        if (!forms.containsKey('')) {
          report.add(
            '- `$lang` `$key`: plural in $lang but not in en; used `_other`',
          );
        }
        text = _convertText(plain);
      }
      arb[id] = text;
      if (lang == 'en') {
        final meta = <String, Object>{'description': 'Legacy key: $key'};
        final names = _placeholders(templateForms.values, plural: isPlural);
        if (names.isNotEmpty) {
          meta['placeholders'] = {
            for (final n in names)
              n: n == 'count' ? {'type': 'int'} : {'type': 'Object'},
          };
        }
        arb['@$id'] = meta;
      }
    }
    // Flutter-only strings survive every re-import.
    for (final MapEntry(key: id, value: entry) in flutterOnly.entries) {
      final text = entry[lang] ?? entry['en'];
      if (text is! String) continue;
      arb[id] = text;
      if (lang == 'en') {
        arb['@$id'] = {
          'description': entry['description'] ?? '',
          if (entry['placeholders'] != null)
            'placeholders': entry['placeholders'] as Object,
        };
      }
    }
    for (final key in byKey.keys) {
      if (!ids.containsKey(key)) {
        report.add('- `$lang` has `$key` that en lacks; skipped');
      }
    }
    final out = File('$root/lib/l10n/app_$lang.arb')
      ..createSync(recursive: true);
    out.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(arb)}\n',
    );
    stdout.writeln(
      'wrote ${out.path} (${arb.keys.where((k) => !k.startsWith('@')).length} messages)',
    );
  }

  File(
    '$root/tool/i18n_key_map.json',
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(ids)}\n');
  File('$root/tool/i18n_report.md').writeAsStringSync(
    '# i18n conversion report\n\n'
    'Generated by `dart run tool/i18n_to_arb.dart`. Each line is a legacy '
    'string that did not map 1:1. Fix it in the ARB file (or in legacy-rn '
    'and re-run) and tick it off in docs/migration/TRACKER.md.\n\n'
    '${report.isEmpty ? '_No issues._\n' : '${report.join('\n')}\n'}',
  );
  stdout.writeln('${ids.length} keys, ${report.length} report lines');
}

void _flatten(
  Map<String, dynamic> json,
  String prefix,
  void Function(String key, String value) emit,
) {
  json.forEach((k, v) {
    final key = '$prefix.$k';
    if (v is Map<String, dynamic>) {
      _flatten(v, key, emit);
    } else if (v is String) {
      emit(key, v);
    } else {
      throw FormatException('Non-string value at $key');
    }
  });
}

String _arbId(String key) {
  final parts = key
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((p) => p.isNotEmpty)
      .toList();
  final buffer = StringBuffer(parts.first.toLowerCase());
  for (final p in parts.skip(1)) {
    buffer.write(p[0].toUpperCase());
    buffer.write(p.substring(1));
  }
  var id = buffer.toString();
  if (RegExp(r'^[0-9]').hasMatch(id)) id = 'k$id';
  return id;
}

String _convertText(String text) =>
    text.replaceAllMapped(interpolation, (m) => '{${m.group(1)}}');

String _icuPlural(Map<String, String> forms) {
  final parts = <String>[];
  for (final form in pluralForms) {
    final text = forms[form];
    if (text != null) parts.add('$form{${_convertText(text)}}');
  }
  return '{count, plural, ${parts.join(' ')}}';
}

List<String> _placeholders(Iterable<String> texts, {required bool plural}) {
  final names = <String>{if (plural) 'count'};
  for (final t in texts) {
    for (final m in interpolation.allMatches(t)) {
      names.add(m.group(1)!);
    }
  }
  return names.toList();
}

Map<String, Map<String, Object?>> _flutterOnly(String root) {
  final file = File('$root/lib/l10n/flutter_only_strings.json');
  if (!file.existsSync()) return {};
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  return {
    for (final e in json.entries)
      if (!e.key.startsWith('_'))
        e.key: (e.value as Map).cast<String, Object?>(),
  };
}
