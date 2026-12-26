// Ports of legacy-rn/src/components/{form-field,date-field,time-field}.tsx
// and src/lib/input-surface.ts: the inputs every log form is built from.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../l10n/gen/app_localizations.dart';
import 'tw.dart';

/// Legacy `inputSurface`: card (or elevated when disabled) with a danger
/// border on error.
BoxDecoration inputSurface(
  AppPalette p, {
  bool error = false,
  bool disabled = false,
  double radius = 20,
}) => BoxDecoration(
  color: disabled ? p.backgroundElevated : p.card,
  border: Border.all(color: error ? p.danger : p.border),
  borderRadius: BorderRadius.circular(radius),
);

/// Legacy `FormField`: a labelled text input in its own card (the App UI
/// design puts the label inside, over the value), with optional hint and
/// error lines. (`FormField` is taken by Flutter.)
class AppFormField extends StatelessWidget {
  const AppFormField({
    super.key,
    required this.label,
    this.controller,
    this.onChanged,
    this.placeholder,
    this.hint,
    this.error,
    this.mono = false,
    this.obscureText = false,
    this.bold = false,
    this.editable = true,
    this.keyboardType,
    this.inputFormatters,
    this.maxLines = 1,
    this.minLines,
    this.textAlign,
    this.autofocus = false,
    this.textInputAction,
    this.onSubmitted,
    this.textCapitalization = TextCapitalization.none,
    this.semanticLabel,
    this.trailing,
    this.accent = false,
  });

  final String label;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final String? placeholder;
  final String? hint;
  final String? error;
  final bool mono;

  /// Legacy `secureTextEntry`.
  final bool obscureText;

  /// Emphasises the value, e.g. the total on a money form.
  final bool bold;
  final bool editable;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLines;
  final int? minLines;
  final TextAlign? textAlign;
  final bool autofocus;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final TextCapitalization textCapitalization;
  final String? semanticLabel;
  final Widget? trailing;

  /// App UI design: the figure a form adds up to (a fill-up's total) sits on
  /// the accent fill, larger.
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final disabled = !editable;
    final ink = accent ? p.onAmberFill : p.foreground;
    final color = disabled ? p.foregroundMuted : ink;
    final style = accent
        ? TextStyle(
            fontFamily: tw(
              TwSize.base,
              TwWeight.medium,
              ink,
              mono: true,
            ).fontFamily,
            fontSize: 28,
            height: 34 / 28,
            fontWeight: FontWeight.w500,
            color: color,
          )
        : tw(
            TwSize.base,
            bold ? TwWeight.bold : TwWeight.regular,
            color,
            mono: mono || bold,
          ).copyWith(fontSize: 17, height: 24 / 17);
    final description = [
      if (hint != null && hint!.isNotEmpty) hint!,
      if (error != null && error!.isNotEmpty) error!,
    ].join('. ');
    final hasError = error != null && error!.isNotEmpty;
    // App UI design: the label sits inside the field's card, over the value.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(1.5),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 11),
          decoration: accent
              ? BoxDecoration(
                  color: p.amberFill,
                  border: hasError ? Border.all(color: p.danger) : null,
                  borderRadius: BorderRadius.circular(20),
                )
              : inputSurface(p, error: hasError, disabled: disabled),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 2,
            children: [
              ExcludeSemantics(
                child: Text(
                  label,
                  style: tw(
                    TwSize.sm,
                    TwWeight.regular,
                    accent ? p.onAmberFill : p.foregroundMuted,
                  ),
                ),
              ),
              Row(
                spacing: sp(2),
                children: [
                  Expanded(
                    child: Semantics(
                      label: semanticLabel ?? label,
                      hint: description.isEmpty ? null : description,
                      textField: true,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: sp(6)),
                        child: TextField(
                          controller: controller,
                          onChanged: onChanged,
                          readOnly: disabled,
                          obscureText: obscureText,
                          keyboardType: keyboardType,
                          inputFormatters: inputFormatters,
                          maxLines: maxLines,
                          minLines: minLines,
                          autofocus: autofocus,
                          textInputAction: textInputAction,
                          onSubmitted: onSubmitted,
                          textCapitalization: textCapitalization,
                          textAlign: textAlign ?? TextAlign.start,
                          style: style,
                          cursorColor: accent ? p.onAmberFill : p.brand,
                          decoration: InputDecoration.collapsed(
                            hintText: placeholder,
                            hintStyle: style.copyWith(
                              color: accent
                                  ? p.onAmberFill.withValues(alpha: 0.55)
                                  : p.foregroundMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ],
          ),
        ),
        if (hint != null && hint!.isNotEmpty)
          Text(
            hint!,
            style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
          ),
        if (error != null && error!.isNotEmpty)
          Semantics(
            liveRegion: true,
            child: Text(
              error!,
              style: tw(TwSize.xs, TwWeight.regular, p.foreground),
            ),
          ),
      ],
    );
  }
}

/// A bordered button showing a value or its placeholder, with an icon.
class _PickerButton extends StatelessWidget {
  const _PickerButton({
    required this.label,
    required this.text,
    required this.muted,
    required this.icon,
    required this.error,
    required this.onTap,
  });

  final String label;
  final String text;
  final bool muted;
  final IconData icon;
  final bool error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressed(
      opacity: 1,
      semanticLabel: '$label: $text',
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 11),
        decoration: inputSurface(p, error: error),
        child: ExcludeSemantics(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      label,
                      style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
                    ),
                    Text(
                      text,
                      style: tw(
                        TwSize.base,
                        TwWeight.regular,
                        muted ? p.foregroundMuted : p.foreground,
                        mono: true,
                      ).copyWith(fontSize: 17, height: 24 / 17),
                    ),
                  ],
                ),
              ),
              Icon(icon, size: 20, color: p.foregroundMuted),
            ],
          ),
        ),
      ),
    );
  }
}

List<Widget> _notes(AppPalette p, String? error, String? hint) => [
  if (error != null && error.isNotEmpty)
    Text(error, style: tw(TwSize.xs, TwWeight.regular, p.danger)),
  if (hint != null && hint.isNotEmpty)
    Text(hint, style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted)),
];

/// Legacy fade-in modal over `bg-black/60 px-6`, card `rounded-[20px] p-4`.
Future<T?> _showPickerDialog<T>(BuildContext context, WidgetBuilder builder) =>
    showGeneralDialog<T>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0x99000000),
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (dialog, _, _) => SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: sp(6)),
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(sp(4)),
                decoration: BoxDecoration(
                  color: dialog.palette.card,
                  border: Border.all(color: dialog.palette.border),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: builder(dialog),
              ),
            ),
          ),
        ),
      ),
    );

class _DialogHeader extends StatelessWidget {
  const _DialogHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: EdgeInsets.only(bottom: sp(3)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: tw(TwSize.lg, TwWeight.bold, p.foreground),
            ),
          ),
          Pressed(
            semanticLabel: AppLocalizations.of(context).commonClose,
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: sp(9),
              height: sp(9),
              decoration: BoxDecoration(
                color: p.backgroundElevated,
                shape: BoxShape.circle,
              ),
              child: Icon(Ionicons.close, size: 20, color: p.foreground),
            ),
          ),
        ],
      ),
    );
  }
}

/// Legacy `parseISO`: a real local calendar date, or null.
DateTime? parseIsoDate(String value) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value.trim());
  if (m == null) return null;
  final y = int.parse(m[1]!), mo = int.parse(m[2]!), d = int.parse(m[3]!);
  final date = DateTime(y, mo, d);
  if (date.year != y || date.month != mo || date.day != d) return null;
  return date;
}

/// Legacy `DateField`: a YYYY-MM-DD value picked from a Sunday-first month
/// grid with locale month and weekday names.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.error,
    this.hint,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String? error;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final empty = value.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(1.5),
      children: [
        _PickerButton(
          label: label,
          text: empty ? l.commonDateTimeSelectDate : value,
          muted: empty,
          icon: Ionicons.calendarOutline,
          error: error != null && error!.isNotEmpty,
          onTap: () async {
            final picked = await _showPickerDialog<String>(
              context,
              (_) => _Calendar(value: value),
            );
            if (picked != null) onChanged(picked);
          },
        ),
        ..._notes(p, error, hint),
      ],
    );
  }
}

class _Calendar extends ConsumerStatefulWidget {
  const _Calendar({required this.value});
  final String value;

  @override
  ConsumerState<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends ConsumerState<_Calendar> {
  late final DateTime? _selected = parseIsoDate(widget.value);
  final _today = DateTime.now();
  late var _year = (_selected ?? _today).year;
  late var _month = (_selected ?? _today).month;

  void _go(int offset) {
    final next = DateTime(_year, _month + offset);
    setState(() {
      _year = next.year;
      _month = next.month;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final lang = ref.watch(languageProvider).languageCode;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // 2026-09-13 is a Sunday: labels follow the Sunday-first grid.
    final weekdays = [
      for (var i = 0; i < 7; i++)
        DateFormat.E(lang).format(DateTime(2026, 9, 13 + i)),
    ];
    final monthName = DateFormat.LLLL(lang).format(DateTime(2026, _month));
    final lead = DateTime(_year, _month).weekday % 7;
    final days = DateTime(_year, _month + 1, 0).day;
    final todayIso = isoDate(_today);

    Widget navButton(String label, IconData icon, int offset, bool after) =>
        Expanded(
          child: Pressed(
            opacity: 0.8,
            semanticLabel: label,
            onTap: () => _go(offset),
            child: Container(
              padding: EdgeInsets.symmetric(vertical: sp(3)),
              decoration: BoxDecoration(
                color: p.backgroundElevated,
                border: Border.all(color: p.border),
                borderRadius: BorderRadius.circular(radiusXl),
              ),
              child: ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: sp(1),
                  children: [
                    if (!after) Icon(icon, size: 18, color: p.brand),
                    Text(
                      label,
                      style: tw(TwSize.sm, TwWeight.medium, p.foreground),
                    ),
                    if (after) Icon(icon, size: 18, color: p.brand),
                  ],
                ),
              ),
            ),
          ),
        );

    return LayoutBuilder(
      builder: (context, box) {
        final cell = box.maxWidth / 7;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DialogHeader('$monthName $_year'),
            Padding(
              padding: EdgeInsets.only(bottom: sp(1)),
              child: Row(
                children: [
                  for (final w in weekdays)
                    SizedBox(
                      width: cell,
                      child: Text(
                        w,
                        textAlign: TextAlign.center,
                        style: tw(
                          TwSize.xs,
                          TwWeight.medium,
                          p.foregroundMuted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Wrap(
              children: [
                for (var i = 0; i < lead; i++) SizedBox(width: cell),
                for (var day = 1; day <= days; day++)
                  _dayCell(
                    cell,
                    day,
                    isoDate(DateTime(_year, _month, day)),
                    todayIso,
                  ),
              ],
            ),
            Padding(
              padding: EdgeInsets.only(top: sp(3)),
              child: Row(
                spacing: sp(2),
                children: [
                  navButton(
                    l.commonDateTimePrev,
                    rtl ? Ionicons.chevronForward : Ionicons.chevronBack,
                    -1,
                    false,
                  ),
                  navButton(
                    l.commonDateTimeNext,
                    rtl ? Ionicons.chevronBack : Ionicons.chevronForward,
                    1,
                    true,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _dayCell(double width, int day, String iso, String todayIso) {
    final p = context.palette;
    final selected = _selected != null && iso == widget.value;
    final today = iso == todayIso;
    return Pressed(
      opacity: 1,
      semanticLabel: iso,
      onTap: () => Navigator.of(context).pop(iso),
      child: Container(
        width: width,
        height: sp(10),
        margin: EdgeInsets.symmetric(vertical: sp(0.5)),
        decoration: selected
            ? BoxDecoration(
                color: p.brand,
                borderRadius: BorderRadius.circular(999),
              )
            : null,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              '$day',
              style: tw(
                TwSize.base,
                selected ? TwWeight.semibold : TwWeight.regular,
                selected ? p.onBrand : p.foreground,
              ),
            ),
            if (today && !selected)
              Positioned(
                bottom: sp(1),
                child: Container(
                  width: sp(1),
                  height: sp(1),
                  decoration: BoxDecoration(
                    color: p.brand,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _pad(int n) => n.toString().padLeft(2, '0');

/// Legacy `parseTime`: HH:MM within range, or null.
({int hours, int minutes})? parseClockTime(String value) {
  final m = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(value.trim());
  if (m == null) return null;
  final h = int.parse(m[1]!), min = int.parse(m[2]!);
  if (h > 23 || min > 59) return null;
  return (hours: h, minutes: min);
}

/// Legacy `TimeField`: HH:MM from two wrapping steppers.
class TimeField extends StatelessWidget {
  const TimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.error,
    this.hint,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String? error;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final empty = value.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(1.5),
      children: [
        _PickerButton(
          label: label,
          text: empty ? l.commonDateTimeSelectTime : value,
          muted: empty || !isValidTime(value),
          icon: Ionicons.timeOutline,
          error: error != null && error!.isNotEmpty,
          onTap: () async {
            final start =
                parseClockTime(value) ??
                parseClockTime(nowTime()) ??
                (hours: 12, minutes: 0);
            final picked = await _showPickerDialog<String>(
              context,
              (_) => _Clock(start: start),
            );
            if (picked != null) onChanged(picked);
          },
        ),
        ..._notes(p, error, hint),
      ],
    );
  }
}

class _Clock extends StatefulWidget {
  const _Clock({required this.start});
  final ({int hours, int minutes}) start;

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  late var _hours = widget.start.hours;
  late var _minutes = widget.start.minutes;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DialogHeader(l.commonDateTimePickTime),
        Padding(
          padding: EdgeInsets.symmetric(vertical: sp(2)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Stepper(
                label: l.commonDateTimeHours,
                value: _hours,
                max: 23,
                onChanged: (v) => setState(() => _hours = v),
              ),
              Text(
                ':',
                style: tw(
                  TwSize.x4l,
                  TwWeight.bold,
                  p.foregroundMuted,
                  mono: true,
                ),
              ),
              _Stepper(
                label: l.commonDateTimeMinutes,
                value: _minutes,
                max: 59,
                onChanged: (v) => setState(() => _minutes = v),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.only(top: sp(3)),
          child: Row(
            spacing: sp(2),
            children: [
              Expanded(
                child: Pressed(
                  opacity: 0.8,
                  onTap: () {
                    final now = parseClockTime(nowTime());
                    if (now != null) {
                      setState(() {
                        _hours = now.hours;
                        _minutes = now.minutes;
                      });
                    }
                  },
                  child: Container(
                    alignment: Alignment.center,
                    padding: EdgeInsets.symmetric(vertical: sp(3)),
                    decoration: BoxDecoration(
                      color: p.backgroundElevated,
                      border: Border.all(color: p.border),
                      borderRadius: BorderRadius.circular(radiusXl),
                    ),
                    child: Text(
                      l.commonDateTimeNow,
                      style: tw(TwSize.sm, TwWeight.medium, p.foreground),
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Pressed(
                  opacity: 0.9,
                  onTap: () =>
                      Navigator.of(context)
                          .pop('${_pad(_hours)}:${_pad(_minutes)}'),
                  child: Container(
                    alignment: Alignment.center,
                    padding: EdgeInsets.symmetric(vertical: sp(3)),
                    decoration: BoxDecoration(
                      color: p.brand,
                      borderRadius: BorderRadius.circular(radiusXl),
                    ),
                    child: Text(
                      l.commonDateTimeDone,
                      style: tw(TwSize.sm, TwWeight.semibold, p.onBrand),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    Widget arrow(IconData icon, String semantic, int next) => Pressed(
      semanticLabel: semantic,
      onTap: () => onChanged(next),
      child: Container(
        width: sp(11),
        height: sp(11),
        decoration: BoxDecoration(
          color: p.backgroundElevated,
          shape: BoxShape.circle,
        ),
        // palette.amber (JS), as legacy.
        child: Icon(icon, size: 22, color: p.amber),
      ),
    );
    return Expanded(
      child: Column(
        spacing: sp(2),
        children: [
          Text(
            label.toUpperCase(),
            style: tw(
              TwSize.xs,
              TwWeight.medium,
              p.foregroundMuted,
              wider: true,
            ),
          ),
          arrow(
            Ionicons.chevronUp,
            l.commonListSelectIncrease(label),
            value >= max ? 0 : value + 1,
          ),
          Text(
            _pad(value),
            style: tw(TwSize.x4l, TwWeight.bold, p.foreground, mono: true),
          ),
          arrow(
            Ionicons.chevronDown,
            l.commonListSelectDecrease(label),
            value <= 0 ? max : value - 1,
          ),
        ],
      ),
    );
  }
}
