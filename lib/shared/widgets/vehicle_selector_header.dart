// Port of legacy-rn/src/components/reports/vehicle-selector-header.tsx: a
// vehicle pill that picks one vehicle or the whole fleet (Reminders and
// Reports).
export '../../domain/reports/types.dart' show VehicleScope;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../core/garage_selection.dart';
import '../../app/theme.dart';
import '../../data/vehicles/vehicles.dart';
import '../../domain/reports/types.dart' show VehicleScope;
import '../../l10n/gen/app_localizations.dart';
import 'tw.dart';
import 'vehicle_dropdown.dart';

class VehicleSelectorHeader extends StatelessWidget {
  const VehicleSelectorHeader({
    super.key,
    required this.vehicles,
    required this.scope,
    required this.onScope,
    this.onShare,
    this.trailing,
  });

  final List<Vehicle> vehicles;
  final VehicleScope scope;
  final ValueChanged<VehicleScope> onScope;
  final VoidCallback? onShare;

  /// Beside the pill, e.g. the reminders' "1 overdue · 4 on track".
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final selected = scope.isAll
        ? null
        : vehicles.where((v) => v.id == scope.vehicleId).firstOrNull;
    return Padding(
      padding: EdgeInsets.fromLTRB(sp(4), sp(2), sp(4), sp(3)),
      child: Row(
        spacing: sp(3),
        children: [
          // App UI design: the vehicle as a compact pill.
          Semantics(
            button: true,
            label: l.vehiclesDropdownSelectVehicle,
            hint: l.reportsHeaderChangeVehicle,
            child: Pressed(
              onTap: () => _open(context),
              child: Container(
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
                        selected?.displayName ?? l.reportsFiltersAllVehicles,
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
            ),
          ),
          Expanded(child: trailing ?? const SizedBox.shrink()),
          if (onShare != null)
            Pressed(
              semanticLabel: l.reportsHeaderShare,
              onTap: onShare,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Ionicons.shareOutline,
                  size: 20,
                  color: p.foreground,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final picked = await showGeneralDialog<VehicleScope>(
      context: context,
      barrierDismissible: true,
      barrierLabel: AppLocalizations.of(context).commonClose,
      barrierColor: const Color(0x80000000),
      // animationType="fade"
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (dialog, _, _) => _ScopeSheet(
        vehicles: vehicles,
        scope: scope,
        onGarage: () {
          Navigator.of(dialog).pop();
          // Legacy applied the pick when this screen regained focus; the
          // screen is alive under the Garage, so it applies at once.
          final request = registerGarageSelection(
            (v) => onScope(VehicleScope.vehicle(v.id)),
          );
          context.push('/garage?pickerId=$request');
        },
      ),
    );
    if (picked != null) onScope(picked);
  }
}

class _ScopeSheet extends StatelessWidget {
  const _ScopeSheet({
    required this.vehicles,
    required this.scope,
    required this.onGarage,
  });

  final List<Vehicle> vehicles;
  final VehicleScope scope;
  final VoidCallback onGarage;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    final bottom = media.padding.bottom > 16 ? media.padding.bottom : 16.0;
    return Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.7),
          padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), bottom),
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
                padding: EdgeInsets.only(bottom: sp(3)),
                child: Text(
                  l.vehiclesDropdownYourCars,
                  style: tw(TwSize.lg, TwWeight.semibold, p.foreground),
                ),
              ),
              _Option(
                selected: scope.isAll,
                leading: _Badge(
                  selected: scope.isAll,
                  icon: scope.isAll ? Ionicons.checkmark : Ionicons.speedometer,
                ),
                title: l.reportsFiltersAllVehicles,
                subtitle: l.reportsHeaderAllVehiclesSubtitle(vehicles.length),
                onTap: () =>
                    Navigator.of(context).pop(const VehicleScope.all()),
              ),
              Container(height: 1, color: p.border),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  children: [
                    for (final v in vehicles)
                      _vehicleOption(context, v, scope.vehicleId == v.id),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.only(top: sp(3)),
                child: Pressed(
                  semanticLabel: l.vehiclesDropdownGoToGarage,
                  onTap: onGarage,
                  child: CustomPaint(
                    foregroundPainter: DashedBorderPainter(p.border),
                    child: Container(
                      constraints: BoxConstraints(minHeight: sp(12)),
                      padding: EdgeInsets.symmetric(vertical: sp(3)),
                      child: ExcludeSemantics(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: sp(2),
                          children: [
                            Icon(
                              Ionicons.carSportOutline,
                              size: 20,
                              color: p.brand,
                            ),
                            Text(
                              l.vehiclesDropdownGoToGarage,
                              style: tw(
                                TwSize.base,
                                TwWeight.semibold,
                                p.brand,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _vehicleOption(BuildContext context, Vehicle v, bool selected) =>
      _Option(
        selected: selected,
        leading: VehiclePhoto(
          uri: v.photoUri,
          size: 40,
          fallback: _Badge(
            selected: selected,
            icon: selected ? Ionicons.checkmark : Ionicons.carSport,
          ),
        ),
        title: v.displayName,
        subtitle: '${v.make} ${v.model}'.trim(),
        onTap: () => Navigator.of(context).pop(VehicleScope.vehicle(v.id)),
      );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.selected, required this.icon});

  final bool selected;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: sp(10),
      height: sp(10),
      decoration: BoxDecoration(
        color: selected ? p.brand.withValues(alpha: 0.2) : p.backgroundElevated,
        borderRadius: BorderRadius.circular(radiusXl),
      ),
      child: Icon(
        icon,
        size: 18,
        color: selected ? p.brand : p.foregroundMuted,
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.selected,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: title,
      child: Pressed(
        button: false,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: sp(2), vertical: sp(3)),
          child: Row(
            spacing: sp(3),
            children: [
              leading,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      // font-sans-medium with RN's default 14px size.
                      style: tw(TwSize.base, TwWeight.medium, p.foreground),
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
            ],
          ),
        ),
      ),
    );
  }
}
