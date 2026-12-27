// Port of legacy-rn/src/app/app-settings.tsx: formats, units and reminder
// preferences. Every change is saved the moment it is made.
import 'color_theme_picker.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../data/settings/app_settings.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/language_selector.dart' show languageNames;
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/tw.dart';
import '../../data/settings/currency_catalog.dart';

/// Legacy `fillLabelFor`.
String fillUnitLabel(AppLocalizations l, String key) => switch (key) {
  'gallon_us' => l.settingsFillUnitsGallonUs,
  'gallon_imperial' => l.settingsFillUnitsGallonImperial,
  'kg' => l.settingsFillUnitsKg,
  'm3' => l.settingsFillUnitsM3,
  'gge' => l.settingsFillUnitsGge,
  _ => l.settingsFillUnitsLiter,
};

/// Legacy's "HH:MM" check for the notification time.
final reminderTimePattern = RegExp(r'^([01]?\d|2[0-3]):[0-5]\d$');

class AppSettingsScreen extends ConsumerStatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  ConsumerState<AppSettingsScreen> createState() => _AppSettingsState();
}

class _AppSettingsState extends ConsumerState<AppSettingsScreen> {
  late final _advance = TextEditingController(
    text: jsNumberString(ref.read(settingsProvider).reminderAdvanceKm),
  );
  late final _time = TextEditingController(
    text: ref.read(settingsProvider).reminderTime,
  );
  final _timeFocus = FocusNode();

  @override
  void dispose() {
    _advance.dispose();
    _time.dispose();
    _timeFocus.dispose();
    super.dispose();
  }

  void _set(SettingKey key, Object value) =>
      ref.read(settingsProvider.notifier).update({key: value});

  String _currencyCode(AppSettings s, AppLocalizations l) =>
      s.currency == 'custom'
      ? (s.customCurrencyCode.isEmpty
            ? l.settingsCurrencyCustom
            : s.customCurrencyCode)
      : s.currency;

  Future<void> _optionSheet({
    required String title,
    required IconData icon,
    required List<(String, String)> options,
    required String value,
    required SettingKey key,
  }) => _showSheet(
    context,
    title: title,
    child: Semantics(
      label: title,
      child: Column(
        children: [
          for (final (k, label) in options)
            _OptionRow(
              icon: icon,
              label: label,
              selected: k == value,
              onTap: () {
                _set(key, k);
                Navigator.of(context).pop();
              },
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final s = ref.watch(settingsProvider);
    final f = ref.watch(appFormatProvider);
    final language = ref.watch(languageProvider).languageCode;
    final unit = f.odometerUnitSuffix();
    final code = _currencyCode(s, l);
    final example = [
      f.date(todayIso()),
      '${s.currencySymbol} $code',
      f.money(1234.56),
      f.km(12345.6, s.odometerUnit),
      '${formatFillAmount(42.5)} ${f.fillUnitSuffix}',
      f.efficiency(7.5),
    ].map(ltrIsolate).join(' · ');

    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sp(4)),
              child: ScreenHeader(title: l.settingsTitle, backTo: '/settings'),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(16)),
                children: [
                  // App UI design: the example on the brand fill first.
                  Container(
                    padding: EdgeInsets.all(sp(5)),
                    decoration: BoxDecoration(
                      color: p.brand,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Text(
                      l.settingsExample(example),
                      style: tw(TwSize.base, TwWeight.semibold, p.onBrand),
                    ),
                  ),
                  SizedBox(height: sp(4)),
                  _SegmentedRow(
                    label: l.settingsThemeLabel,
                    options: [
                      ('light', l.settingsThemeLight),
                      ('dark', l.settingsThemeDark),
                      ('auto', l.settingsThemeAuto),
                    ],
                    value: s.theme,
                    onChanged: (v) => _set(SettingKey.theme, v),
                  ),
                  SizedBox(height: sp(3)),
                  _Section(
                    title: l.settingsFormats,
                    children: [
                      _PickerRow(
                        key: const Key('color-theme-row'),
                        label: l.settingsColorThemeTitle,
                        value:
                            '${colorThemeName(l, ref.watch(effectiveColorThemeProvider))} · Pro',
                        onTap: () => context.push('/pro'),
                      ),
                      _PickerRow(
                        label: l.settingsLanguageLabel,
                        value: languageNames[language] ?? language,
                        onTap: () => context.push('/language'),
                      ),
                      _PickerRow(
                        label: l.settingsDateFormatLabel,
                        value: s.dateFormat,
                        onTap: () => _optionSheet(
                          title: l.settingsDateFormatTitle,
                          icon: Ionicons.calendarOutline,
                          options: [for (final d in dateFormats) (d, d)],
                          value: s.dateFormat,
                          key: SettingKey.dateFormat,
                        ),
                      ),
                      _PickerRow(
                        label: l.settingsCurrencyLabel,
                        // LRI…PDI keeps "$ USD" in order inside RTL text.
                        value: '\u2066${s.currencySymbol} $code\u2069',
                        onTap: () => _showSheet(
                          context,
                          title: l.settingsCurrencyTitle,
                          child: const _CurrencySheet(),
                        ),
                      ),
                      _CheckRow(
                        label: l.settingsDecimalsThreeDigits,
                        hint: l.settingsDecimalsThreeDigitsHint,
                        value: s.showThreeDecimals,
                        onChanged: (v) => _set(SettingKey.showThreeDecimals, v),
                      ),
                      _CheckRow(
                        label: l.settingsDecimalsDisplayDigits,
                        hint: l.settingsDecimalsDisplayDigitsHint,
                        value: s.showDecimalDigits,
                        onChanged: (v) => _set(SettingKey.showDecimalDigits, v),
                      ),
                    ],
                  ),
                  SizedBox(height: sp(5)),
                  _Section(
                    title: l.settingsUnits,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(bottom: sp(1)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: EdgeInsets.only(top: sp(3)),
                              child: Row(
                                spacing: sp(3),
                                children: [
                                  Expanded(
                                    child: Text(
                                      l.settingsOdometerLabel,
                                      style: tw(
                                        TwSize.base,
                                        TwWeight.semibold,
                                        p.foreground,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    s.odometerUnit.toUpperCase(),
                                    style: tw(
                                      TwSize.base,
                                      TwWeight.regular,
                                      p.foreground,
                                      mono: true,
                                    ),
                                  ),
                                  _Badge(l.settingsOdometerDefault),
                                ],
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.only(bottom: sp(2)),
                              child: Text(
                                l.settingsOdometerHint,
                                style: tw(
                                  TwSize.sm,
                                  TwWeight.regular,
                                  p.foreground,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      _PickerRow(
                        label: l.settingsFillUnitsLabel,
                        value: fillUnitLabel(l, s.fillUnit),
                        onTap: () => _optionSheet(
                          title: l.settingsFillUnitsTitle,
                          icon: Ionicons.waterOutline,
                          options: [
                            for (final k in fillUnits.keys)
                              (k, fillUnitLabel(l, k)),
                          ],
                          value: s.fillUnit,
                          key: SettingKey.fillUnit,
                        ),
                      ),
                      _PickerRow(
                        label: l.settingsEfficiencyLabel,
                        value:
                            efficiencyUnits[s.efficiencyUnit] ??
                            s.efficiencyUnit,
                        onTap: () => _optionSheet(
                          title: l.settingsEfficiencyTitle,
                          icon: Ionicons.speedometerOutline,
                          options: efficiencyUnits.entries
                              .map((e) => (e.key, e.value))
                              .toList(),
                          value: s.efficiencyUnit,
                          key: SettingKey.efficiencyUnit,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: sp(5)),
                  _Section(
                    title: l.settingsReminders,
                    children: [
                      _InputBlock(
                        label: l.settingsRemindersSectionAdvanceNotice(unit),
                        hint: l.settingsRemindersSectionAdvanceHint(
                          _advance.text,
                          unit,
                        ),
                        child: _Input(
                          controller: _advance,
                          label: l.settingsRemindersSectionAdvanceNotice(unit),
                          placeholder:
                              l.settingsRemindersSectionAdvancePlaceholder,
                          keyboardType: TextInputType.number,
                          action: TextInputAction.next,
                          onSubmitted: (_) => _timeFocus.requestFocus(),
                          onChanged: (tx) {
                            setState(() {});
                            // Legacy `Number(tx)`: blank counts as 0.
                            final n = tx.trim().isEmpty
                                ? 0
                                : num.tryParse(tx.trim());
                            if (n != null && n.isFinite && n >= 0) {
                              _set(SettingKey.reminderAdvanceKm, n);
                            }
                          },
                        ),
                      ),
                      _InputBlock(
                        label: l.settingsRemindersSectionBestTime,
                        hint: l.settingsRemindersSectionBestTimeHint,
                        child: _Input(
                          controller: _time,
                          focusNode: _timeFocus,
                          label: l.settingsRemindersSectionBestTime,
                          placeholder: '09:00',
                          action: TextInputAction.done,
                          onChanged: (tx) {
                            if (reminderTimePattern.hasMatch(tx.trim())) {
                              _set(SettingKey.reminderTime, tx.trim());
                            }
                          },
                        ),
                      ),
                      _CheckRow(
                        label: l.settingsRemindersSectionRefueling,
                        hint: l.settingsRemindersSectionRefuelingHint,
                        value: s.reminderRefueling,
                        onChanged: (v) => _set(SettingKey.reminderRefueling, v),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Legacy `OptionSheet`: a bottom sheet with a handle, a title and a
/// scrolling body capped at `max-h-80`.
Future<void> _showSheet(
  BuildContext context, {
  required String title,
  required Widget child,
}) {
  final l = AppLocalizations.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    barrierLabel: l.commonClose,
    builder: (sheet) {
      final p = sheet.palette;
      final media = MediaQuery.of(sheet);
      return Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: Container(
          decoration: BoxDecoration(
            color: p.card,
            border: Border(top: BorderSide(color: p.border)),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.only(
            bottom: media.padding.bottom < 16 ? 16 : media.padding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.only(top: sp(3)),
                child: Center(
                  child: Container(
                    width: sp(10),
                    height: sp(1),
                    decoration: BoxDecoration(
                      color: p.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(sp(4), sp(3), sp(4), sp(1)),
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: tw(TwSize.lg, TwWeight.semibold, p.foreground),
                  ),
                ),
              ),
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: sp(80)),
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: child,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _CurrencySheet extends ConsumerStatefulWidget {
  const _CurrencySheet();

  @override
  ConsumerState<_CurrencySheet> createState() => _CurrencySheetState();
}

class _CurrencySheetState extends ConsumerState<_CurrencySheet> {
  var _adding = false;
  var _submitted = false;
  var _query = '';
  late final Future<List<CurrencyInfo>> _catalog = CurrencyCatalog.load();
  final _search = TextEditingController();
  // Made up front: dispose() must not read ref after unmount.
  late final TextEditingController _symbol;
  late final TextEditingController _code;

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    _symbol = TextEditingController(text: s.customCurrencySymbol);
    _code = TextEditingController(text: s.customCurrencyCode);
  }
  final _symbolFocus = FocusNode();
  final _codeFocus = FocusNode();

  @override
  void dispose() {
    _symbol.dispose();
    _code.dispose();
    _search.dispose();
    _symbolFocus.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _pick(String currency) {
    ref.read(settingsProvider.notifier).update({SettingKey.currency: currency});
    Navigator.of(context).pop();
  }

  void _reset() {
    final s = ref.read(settingsProvider);
    _symbol.text = s.customCurrencySymbol;
    _code.text = s.customCurrencyCode;
  }

  void _add() {
    final symbol = _symbol.text.trim(), code = _code.text.trim();
    setState(() => _submitted = true);
    if (symbol.isEmpty || code.isEmpty) {
      (symbol.isEmpty ? _symbolFocus : _codeFocus).requestFocus();
      return;
    }
    ref.read(settingsProvider.notifier).update({
      SettingKey.currency: 'custom',
      SettingKey.customCurrencySymbol: symbol,
      SettingKey.customCurrencyCode: code,
    });
    FocusScope.of(context).unfocus();
    setState(() => _adding = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final s = ref.watch(settingsProvider);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: sp(2)),
      child: _adding ? _form(p, l) : _list(p, l, s),
    );
  }

  Widget _list(AppPalette p, AppLocalizations l, AppSettings s) {
    final language = Localizations.localeOf(context).languageCode;
    Widget row(String code, String symbol, String caption, [String? name]) {
      final selected = s.currency == code;
      return Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        child: Pressed(
          opacity: 0.7,
          onTap: () => _pick(code),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: sp(2), vertical: sp(3)),
            child: Row(
              spacing: sp(3),
              children: [
                _Bubble(
                  size: sp(9),
                  selected: selected,
                  icon: Ionicons.cashOutline,
                  iconSize: 18,
                ),
                SizedBox(
                  width: sp(10),
                  child: Text(
                    symbol,
                    style: tw(TwSize.base, TwWeight.regular, p.foreground),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (name != null)
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tw(TwSize.sm, TwWeight.medium, p.foreground),
                        ),
                      Text(
                        caption,
                        style: tw(
                          TwSize.sm,
                          TwWeight.regular,
                          p.foregroundMuted,
                          mono: true,
                        ),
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

    return Semantics(
      label: l.settingsCurrencyLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Every currency (assets/data/currencies.json), searchable; the
          // legacy eight lead. Before the catalog loads, the legacy eight.
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sp(2)),
            child: TextField(
              key: const Key('currency-search'),
              controller: _search,
              onChanged: (v) => setState(() => _query = v),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l.commonListSelectSearchPlaceholder,
                prefixIcon: Icon(Ionicons.searchOutline, size: 18),
                isDense: true,
              ),
            ),
          ),
          FutureBuilder<List<CurrencyInfo>>(
            future: _catalog,
            builder: (context, snap) {
              final all = snap.data;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: all == null || all.isEmpty
                    ? [
                        for (final MapEntry(key: code, value: symbol)
                            in currencies.entries)
                          if (code.toLowerCase().contains(
                            _query.trim().toLowerCase(),
                          ))
                            row(code, symbol, code),
                      ]
                    : [
                        for (final c in all)
                          if (c.matches(_query))
                            row(c.code, c.symbol, c.code, c.name(language)),
                      ],
              );
            },
          ),
          if (s.customCurrencySymbol.isNotEmpty)
            row(
              'custom',
              s.customCurrencySymbol,
              s.customCurrencyCode.isEmpty
                  ? l.settingsCurrencyCustom
                  : s.customCurrencyCode,
            ),
          Padding(
            padding: EdgeInsets.only(top: sp(1)),
            child: CustomPaint(
              painter: _DashedTop(p.border),
              child: Pressed(
                opacity: 0.7,
                onTap: () => setState(() {
                  _reset();
                  _submitted = false;
                  _adding = true;
                }),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: sp(3)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: sp(2),
                    children: [
                      Icon(Ionicons.add, size: 18, color: p.brand),
                      Text(
                        s.customCurrencySymbol.isNotEmpty
                            ? l.settingsCurrencyEditCustom
                            : l.settingsCurrencyAddCustom,
                        style: tw(TwSize.base, TwWeight.medium, p.brand),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _form(AppPalette p, AppLocalizations l) {
    Widget field({
      required String label,
      required TextEditingController controller,
      required FocusNode focus,
      required String placeholder,
      required String requiredText,
      required TextInputAction action,
      ValueChanged<String>? onSubmitted,
      bool caps = false,
    }) {
      final invalid = _submitted && controller.text.trim().isEmpty;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(1.5),
        children: [
          Text(label, style: tw(TwSize.sm, TwWeight.medium, p.foreground)),
          _Input(
            controller: controller,
            focusNode: focus,
            label: label,
            hint: invalid ? requiredText : null,
            placeholder: placeholder,
            action: action,
            caps: caps,
            onSubmitted: onSubmitted,
            onChanged: (_) => setState(() {}),
          ),
          if (invalid)
            Semantics(
              liveRegion: true,
              child: Text(
                requiredText,
                style: tw(TwSize.sm, TwWeight.regular, p.foreground),
              ),
            ),
        ],
      );
    }

    Widget button(String label, bool primary, VoidCallback onTap) => Expanded(
      child: Pressed(
        opacity: 0.8,
        semanticLabel: label,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: sp(3)),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: primary ? p.brand : p.backgroundElevated,
            border: primary ? null : Border.all(color: p.border),
            borderRadius: BorderRadius.circular(radiusXl),
          ),
          child: Text(
            label,
            style: tw(
              TwSize.sm,
              TwWeight.semibold,
              primary ? p.onBrand : p.foreground,
            ),
          ),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(top: sp(1), bottom: sp(2)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(3),
        children: [
          field(
            label: l.settingsCurrencySymbol,
            controller: _symbol,
            focus: _symbolFocus,
            placeholder: l.settingsCurrencySymbolPlaceholder,
            requiredText: l.settingsCurrencySymbolRequired,
            action: TextInputAction.next,
            onSubmitted: (_) => _codeFocus.requestFocus(),
          ),
          field(
            label: l.settingsCurrencyCode,
            controller: _code,
            focus: _codeFocus,
            placeholder: l.settingsCurrencyCodePlaceholder,
            requiredText: l.settingsCurrencyCodeRequired,
            action: TextInputAction.done,
            caps: true,
          ),
          Padding(
            padding: EdgeInsets.only(top: sp(1)),
            child: Row(
              spacing: sp(2),
              children: [
                button(l.commonCancel, false, () {
                  _reset();
                  FocusScope.of(context).unfocus();
                  setState(() => _adding = false);
                }),
                button(l.commonAdd, true, _add),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// `border-t border-dashed`.
class _DashedTop extends CustomPainter {
  _DashedTop(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, 0.5), Offset(x + 3, 0.5), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedTop old) => old.color != color;
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  // App UI design: a sentence-case caption over one borderless card whose
  // rows are split by hairlines.
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(2),
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: sp(1)),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: tw(TwSize.sm, TwWeight.semibold, p.foregroundMuted),
            ),
          ),
        ),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (n, child) in children.indexed) ...[
                if (n > 0) Container(height: 1, color: p.background),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: sp(4)),
                  child: child,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SegmentedRow extends StatelessWidget {
  const _SegmentedRow({
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final List<(String, String)> options;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: sp(2)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(1.5),
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sp(1)),
            child: Text(
              label,
              style: tw(TwSize.sm, TwWeight.semibold, p.foregroundMuted),
            ),
          ),
          Semantics(
            label: label,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.backgroundElevated,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  for (final (key, text) in options)
                    Expanded(
                      child: Semantics(
                        inMutuallyExclusiveGroup: true,
                        checked: key == value,
                        button: true,
                        child: Pressed(
                          opacity: 1,
                          onTap: () => onChanged(key),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 40),
                            padding: EdgeInsets.symmetric(vertical: sp(2)),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: key == value ? p.card : null,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              text,
                              style: tw(
                                TwSize.base,
                                key == value
                                    ? TwWeight.semibold
                                    : TwWeight.medium,
                                p.foreground,
                              ).copyWith(fontSize: 15),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: sp(2), vertical: sp(0.5)),
      decoration: BoxDecoration(
        color: p.backgroundElevated,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: tw(TwSize.xs, TwWeight.medium, p.foregroundMuted),
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      button: true,
      child: Pressed(
        opacity: 0.7,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: EdgeInsets.symmetric(vertical: sp(3)),
          child: Row(
            spacing: sp(3),
            children: [
              Expanded(
                child: Text(
                  label,
                  style: tw(TwSize.base, TwWeight.regular, p.foreground),
                ),
              ),
              Text(
                value,
                style: tw(TwSize.base, TwWeight.regular, p.foreground),
              ),
              Icon(
                rtl ? Ionicons.chevronBack : Ionicons.chevronForward,
                size: 16,
                color: p.foreground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.size,
    required this.selected,
    required this.icon,
    required this.iconSize,
  });

  final double size;
  final bool selected;
  final IconData icon;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? p.brand.withValues(alpha: 0.2) : p.backgroundElevated,
      ),
      child: Icon(
        selected ? Ionicons.checkmark : icon,
        size: iconSize,
        color: selected ? p.brand : p.foregroundMuted,
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Pressed(
        opacity: 0.7,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
          child: Row(
            spacing: sp(3),
            children: [
              _Bubble(
                size: sp(8),
                selected: selected,
                icon: icon,
                iconSize: 16,
              ),
              Expanded(
                child: Text(
                  label,
                  style: tw(
                    TwSize.base,
                    selected ? TwWeight.semibold : TwWeight.regular,
                    p.foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// App UI design: label and hint with a switch on the trailing side.
class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.label,
    required this.hint,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      checked: value,
      child: Pressed(
        opacity: 1,
        onTap: () => onChanged(!value),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: sp(3)),
          child: Row(
            spacing: sp(3),
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      label,
                      style: tw(TwSize.base, TwWeight.semibold, p.foreground),
                    ),
                    Text(
                      hint,
                      style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                    ),
                  ],
                ),
              ),
              ExcludeSemantics(
                child: Switch(
                  value: value,
                  onChanged: onChanged,
                  activeTrackColor: p.brand,
                  inactiveTrackColor: p.border,
                  thumbColor: const WidgetStatePropertyAll(Color(0xFFFFFFFF)),
                  trackOutlineColor: const WidgetStatePropertyAll(
                    Color(0x00000000),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InputBlock extends StatelessWidget {
  const _InputBlock({
    required this.label,
    required this.hint,
    required this.child,
  });

  final String label;
  final String hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: sp(3)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(1),
        children: [
          ExcludeSemantics(
            child: Text(
              label,
              style: tw(TwSize.sm, TwWeight.medium, p.foregroundMuted),
            ),
          ),
          child,
          Text(hint, style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted)),
        ],
      ),
    );
  }
}

class _Input extends StatelessWidget {
  const _Input({
    required this.controller,
    required this.label,
    required this.placeholder,
    required this.action,
    required this.onChanged,
    this.focusNode,
    this.hint,
    this.keyboardType,
    this.onSubmitted,
    this.caps = false,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String label;
  final String? hint;
  final String placeholder;
  final TextInputAction action;
  final TextInputType? keyboardType;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool caps;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = tw(TwSize.base, TwWeight.regular, p.foreground, mono: true);
    // App UI design: the value sits in its card row, unboxed.
    const border = OutlineInputBorder(borderSide: BorderSide.none);
    return Semantics(
      label: label,
      hint: hint,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        style: style,
        keyboardType: keyboardType,
        textInputAction: action,
        textCapitalization: caps
            ? TextCapitalization.characters
            : TextCapitalization.none,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        cursorColor: p.brand,
        decoration: InputDecoration(
          isDense: true,
          filled: false,
          hintText: placeholder,
          hintStyle: style.copyWith(color: p.foregroundMuted),
          contentPadding: EdgeInsets.symmetric(vertical: sp(1)),
          border: border,
          enabledBorder: border,
          focusedBorder: border,
        ),
      ),
    );
  }
}
