// Ports of legacy-rn/src/components/vehicle-selector-content.tsx and
// vehicle-dropdown.tsx.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/format.dart';
import '../../app/theme.dart';
import '../../core/garage_selection.dart';
import '../../data/db/legacy_location.dart';
import '../../data/legacy/legacy_files.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import 'form_fields.dart' show OdometerDrums;
import 'tw.dart';

/// The legacy document root, for resolving stored photo URIs.
final documentRootProvider = FutureProvider<Directory>(
  (ref) => LegacyLocation.documentRoot(),
);

/// A vehicle photo from its stored legacy URI, or [fallback].
class VehiclePhoto extends ConsumerWidget {
  const VehiclePhoto({
    super.key,
    required this.uri,
    required this.size,
    required this.fallback,
    this.radius = 12,
  });

  final String? uri;
  final double size;
  final Widget fallback;

  /// The selector's inline style is 12px; the picker uses `rounded-xl`.
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final root = ref.watch(documentRootProvider).value;
    final file = uri == null || root == null
        ? null
        : LegacyFiles.resolve(uri!, root);
    if (file == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.file(
        file,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

/// Vehicle identity with the dashboard odometer, as in the legacy selector.
class VehicleSelectorContent extends ConsumerWidget {
  const VehicleSelectorContent({
    super.key,
    required this.vehicle,
    this.title,
    this.subtitle,
  });

  final Vehicle? vehicle;

  /// Overrides for the name and its second line (the "All vehicles" row).
  final String? title;
  final String? subtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final fmt = ref.watch(appFormatProvider);
    final v = vehicle;
    final value = v == null ? '—' : fmt.number(v.odometer, maxFraction: 1);
    final unit = fmt.odometerUnitSuffix(v?.odometerUnit.name);
    final subtitle =
        this.subtitle ??
        (v == null
            ? ''
            : [v.make, v.model]
                  .where((s) => s.isNotEmpty)
                  .join(' ')
                  .ifEmpty(
                    () => (v.plate ?? '').ifEmpty(
                      () => l.vehiclesDropdownNoPlate,
                    ),
                  ));
    return LayoutBuilder(
      builder: (context, box) =>
          _row(context, p, l, v, value, unit, subtitle, box.maxWidth),
    );
  }

  Widget _row(
    BuildContext context,
    AppPalette p,
    AppLocalizations l,
    Vehicle? v,
    String value,
    String unit,
    String subtitle,
    double maxWidth,
  ) {
    return Row(
      children: [
        VehiclePhoto(
          uri: v?.photoUri,
          size: 40,
          fallback: Container(
            width: sp(10),
            height: sp(10),
            decoration: BoxDecoration(
              color: p.backgroundElevated,
              borderRadius: BorderRadius.circular(radiusXl),
            ),
            child: Icon(Ionicons.carSport, size: 20, color: p.brand),
          ),
        ),
        SizedBox(width: sp(3)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title ?? v?.displayName ?? l.vehiclesDropdownSelectVehicle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tw(TwSize.base, TwWeight.semibold, p.foreground),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
              ),
            ],
          ),
        ),
        if (v != null) ...[
          SizedBox(width: sp(3)),
          // Legacy flexShrink: 1: natural width, squeezed (and the number
          // scaled down) only when the name column has nothing left.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: math.max(0, maxWidth - 40 - sp(3) * 3 - 18),
            ),
            child: Semantics(
              label: '${l.vehiclesDashboardOdometer}: $value $unit',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    l.vehiclesDashboardOdometer.toUpperCase(),
                    style: tw(
                      TwSize.px10,
                      TwWeight.semibold,
                      p.foregroundMuted,
                      wider: true,
                    ),
                  ),
                  // adjustsFontSizeToFit, minimumFontScale 0.65.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text.rich(
                      TextSpan(
                        text: value,
                        style: tw(
                          TwSize.lg,
                          TwWeight.bold,
                          p.brand,
                          mono: true,
                        ),
                        children: [
                          TextSpan(
                            text: ' $unit',
                            style: tw(
                              TwSize.xs,
                              TwWeight.medium,
                              p.foregroundMuted,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        SizedBox(width: sp(3)),
        Icon(Ionicons.chevronDown, size: 18, color: p.foregroundMuted),
      ],
    );
  }
}

/// Legacy's `setVehicles` on a Garage return: [returned] replaces any entry
/// with its id, at the end of the list.
List<Vehicle> withReturnedVehicle(
  List<Vehicle> vehicles,
  int id,
  Vehicle? returned,
) => returned == null
    ? vehicles
    : [...vehicles.where((v) => v.id != id), returned];

extension on String {
  String ifEmpty(String Function() other) => isEmpty ? other() : this;
}

/// The vehicle pill and its picker sheet.
class VehicleDropdown extends StatelessWidget {
  const VehicleDropdown({
    super.key,
    required this.vehicles,
    required this.selectedId,
    required this.onSelect,
    this.hero = false,
    this.heroNote,
  });

  final List<Vehicle> vehicles;
  final int? selectedId;

  /// The Garage's odometer card (App UI design): the vehicle as a chip on
  /// the theme's hero colour, over the odometer in large figures.
  final bool hero;

  /// A line under the hero's odometer ("1,140 km this month").
  final String? heroNote;

  /// A pick from the list, or from the Garage, which also hands back the
  /// vehicle ([returned]) since it may be one the caller has not loaded.
  final void Function(int id, Vehicle? returned) onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final selected = vehicles.where((v) => v.id == selectedId).firstOrNull;
    if (hero) {
      return Pressed(
        semanticLabel: l.vehiclesDropdownSelectVehicle,
        opacity: 0.9,
        onTap: () => _open(context),
        child: _OdometerCard(vehicle: selected, note: heroNote),
      );
    }
    return Pressed(
      semanticLabel: l.vehiclesDropdownSelectVehicle,
      onTap: () => _open(context),
      // App UI design: the vehicle as a pill, its odometer beside it.
      child: Consumer(
        builder: (context, ref, _) {
          final fmt = ref.watch(appFormatProvider);
          return Row(
            spacing: 12,
            children: [
              Container(
                height: 40,
                padding: const EdgeInsetsDirectional.only(start: 16, end: 12),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 200),
                      child: Text(
                        selected?.displayName ??
                            l.vehiclesDropdownSelectVehicle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tw(
                          TwSize.base,
                          TwWeight.semibold,
                          p.foreground,
                        ).copyWith(fontSize: 15),
                      ),
                    ),
                    Icon(Ionicons.chevronDown, size: 16, color: p.foreground),
                  ],
                ),
              ),
              if (selected != null)
                Flexible(
                  child: Text(
                    ltrIsolate(
                      '${fmt.number(selected.odometer, maxFraction: 1)} '
                      '${fmt.odometerUnitSuffix(selected.odometerUnit.name)}',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _open(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    builder: (sheet) => _Picker(
      vehicles: vehicles,
      selectedId: selectedId,
      onSelect: (id) {
        Navigator.of(sheet).pop();
        onSelect(id, null);
      },
      onGarage: () {
        Navigator.of(sheet).pop();
        // A pick in the Garage list comes back here.
        final request = registerGarageSelection((v) => onSelect(v.id, v));
        context.push('/garage?pickerId=$request');
      },
    ),
  );
}

class _OdometerCard extends ConsumerWidget {
  const _OdometerCard({required this.vehicle, this.note});

  final Vehicle? vehicle;
  final String? note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final fmt = ref.watch(appFormatProvider);
    final v = vehicle;
    final unit = fmt.odometerUnitSuffix(v?.odometerUnit.name);
    const onHero = Color(0xFFFFFFFF);
    final chip = [
      v?.displayName ?? l.vehiclesDropdownSelectVehicle,
      if (v != null) [v.make, v.model].where((s) => s.isNotEmpty).join(' '),
    ].where((s) => s.isNotEmpty).join(' · ');
    return Container(
      key: const Key('odometer-card'),
      padding: EdgeInsets.fromLTRB(sp(5), sp(4.5), sp(5), sp(5)),
      decoration: BoxDecoration(
        color: p.hero,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: sp(3),
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: EdgeInsets.symmetric(horizontal: sp(3.5)),
            decoration: BoxDecoration(
              color: p.heroChip,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: sp(2),
              children: [
                Flexible(
                  child: Text(
                    chip,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tw(TwSize.base, TwWeight.medium, onHero),
                  ),
                ),
                const Icon(Ionicons.chevronDown, size: 14, color: onHero),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: sp(1),
            children: [
              Text(
                l.vehiclesDashboardOdometer,
                style: tw(TwSize.base, TwWeight.regular, onHero),
              ),
              // The forms' odometer drums (owner request, 2026-12-27) on a
              // hero-chip tray; figures stay left to right in Arabic too.
              // Screen readers hear the formatted reading.
              Semantics(
                label: v == null
                    ? '—'
                    : '${fmt.number(v.odometer, maxFraction: 1)} $unit',
                child: ExcludeSemantics(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 8,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: p.heroChip,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: OdometerDrums(
                                digits: v == null
                                    ? const ['0']
                                    : odometerDigits(v.odometer),
                                faded: v == null,
                              ),
                            ),
                            Text(
                              unit,
                              style: tw(
                                TwSize.base,
                                TwWeight.medium,
                                p.heroFigure,
                              ).copyWith(fontSize: 18),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (note != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    note!,
                    style: tw(
                      TwSize.base,
                      TwWeight.regular,
                      p.heroFigure,
                    ).copyWith(fontSize: 15),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Picker extends StatefulWidget {
  const _Picker({
    required this.vehicles,
    required this.selectedId,
    required this.onSelect,
    required this.onGarage,
  });

  final List<Vehicle> vehicles;
  final int? selectedId;
  final ValueChanged<int> onSelect;
  final VoidCallback onGarage;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  var _search = '';
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    final many = widget.vehicles.length > 5;
    final q = _search.trim().toLowerCase();
    final visible = many && q.isNotEmpty
        ? widget.vehicles
              .where(
                (v) => '${v.displayName} ${v.plate ?? ''}'
                    .toLowerCase()
                    .contains(q),
              )
              .toList()
        : widget.vehicles;
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: media.size.height - media.padding.top - 24,
        ),
        padding: EdgeInsets.fromLTRB(
          sp(4),
          sp(4),
          sp(4),
          media.padding.bottom > 16 ? media.padding.bottom : 16,
        ),
        decoration: BoxDecoration(
          color: p.card,
          border: Border(top: BorderSide(color: p.border)),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.only(bottom: sp(2)),
              child: Text(
                l.vehiclesDropdownYourCars,
                style: tw(TwSize.lg, TwWeight.semibold, p.foreground),
              ),
            ),
            if (many)
              Container(
                margin: EdgeInsets.only(bottom: sp(2)),
                padding: EdgeInsets.symmetric(
                  horizontal: sp(4),
                  vertical: sp(1),
                ),
                decoration: BoxDecoration(
                  color: p.background,
                  border: Border.all(color: p.border),
                  borderRadius: BorderRadius.circular(radius2xl),
                ),
                child: Row(
                  children: [
                    Icon(Ionicons.search, size: 18, color: p.foregroundMuted),
                    SizedBox(width: sp(2)),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        onChanged: (v) => setState(() => _search = v),
                        textInputAction: TextInputAction.search,
                        style: tw(TwSize.base, TwWeight.regular, p.foreground),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            vertical: sp(2.5),
                          ),
                          hintText: l.vehiclesDropdownSearchCars,
                          hintStyle: tw(
                            TwSize.base,
                            TwWeight.regular,
                            p.foregroundMuted,
                          ),
                        ),
                      ),
                    ),
                    if (_search.isNotEmpty)
                      Pressed(
                        semanticLabel: l.commonSearchClearSearch,
                        onTap: () => setState(() {
                          _controller.clear();
                          _search = '';
                        }),
                        child: Icon(
                          Ionicons.closeCircle,
                          size: 18,
                          color: p.foregroundMuted,
                        ),
                      ),
                  ],
                ),
              ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.manual,
                children: [for (final v in visible) _row(context, v)],
              ),
            ),
            SizedBox(height: sp(2)),
            Pressed(
              onTap: widget.onGarage,
              child: _DashedBox(
                color: p.border,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: sp(3)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Ionicons.carSportOutline, size: 18, color: p.brand),
                      SizedBox(width: sp(2)),
                      Text(
                        l.vehiclesDropdownGoToGarage,
                        style: tw(TwSize.base, TwWeight.medium, p.brand),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, Vehicle v) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final selected = v.id == widget.selectedId;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Pressed(
        button: false,
        onTap: () => widget.onSelect(v.id),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: sp(2), vertical: sp(3)),
          child: Row(
            children: [
              VehiclePhoto(
                uri: v.photoUri,
                size: sp(11),
                radius: radiusXl,
                fallback: Container(
                  width: sp(11),
                  height: sp(11),
                  decoration: BoxDecoration(
                    color: selected
                        ? p.brand.withValues(alpha: 0.2)
                        : p.backgroundElevated,
                    borderRadius: BorderRadius.circular(radiusXl),
                  ),
                  child: Icon(
                    selected ? Ionicons.checkmark : Ionicons.carSport,
                    size: 18,
                    color: selected ? p.brand : p.foregroundMuted,
                  ),
                ),
              ),
              if (selected && v.photoUri != null) ...[
                SizedBox(width: sp(3)),
                Container(
                  width: sp(6),
                  height: sp(6),
                  decoration: BoxDecoration(
                    color: p.brand,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Ionicons.checkmark, size: 14, color: p.onBrand),
                ),
              ],
              SizedBox(width: sp(3)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      v.displayName,
                      style: tw(TwSize.base, TwWeight.medium, p.foreground),
                    ),
                    Text(
                      (v.plate ?? '').isEmpty
                          ? l.vehiclesDropdownNoPlate
                          : v.plate!,
                      style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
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
}

/// `border border-dashed rounded-2xl`.
class _DashedBox extends StatelessWidget {
  const _DashedBox({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: DashedBorderPainter(color), child: child);
}

class DashedBorderPainter extends CustomPainter {
  const DashedBorderPainter(this.color, {this.radius = radius2xl});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(radius),
        ).deflate(0.5),
      );
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 6) {
        canvas.drawPath(metric.extractPath(d, d + 3), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}

/// One drum per character of [odometer]: ASCII digits, no grouping, one
/// decimal kept for hour meters (169720 → 1,6,9,7,2,0; 1234.5 → …,'.',5).
List<String> odometerDigits(num odometer) {
  final tenths = (odometer * 10).round();
  final text = tenths % 10 == 0
      ? (tenths ~/ 10).toString()
      : (tenths / 10).toStringAsFixed(1);
  return text.split('');
}
