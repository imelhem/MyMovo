// Port of legacy-rn/src/components/main-tabs-header.tsx.
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import 'brand_text.dart';
import 'tw.dart';
import 'vehicle_dropdown.dart';

/// Logo, "myMovo - Free" over the screen title, actions, then the vehicle
/// pill. The row follows the locale direction.
class MainTabsHeader extends StatelessWidget {
  const MainTabsHeader({
    super.key,
    this.vehicles = const [],
    this.selectedId,
    this.onSelectVehicle,
    this.actions = const [],
    this.title,
    this.vehicleAccessory,
    this.showVehicleSelector = true,
  });

  final List<Vehicle> vehicles;
  final int? selectedId;
  final ValueChanged<int>? onSelectVehicle;
  final List<Widget> actions;
  final String? title;
  final Widget? vehicleAccessory;
  final bool showVehicleSelector;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final showPill =
        showVehicleSelector &&
        onSelectVehicle != null &&
        vehicles.any((v) => v.id == selectedId);
    return ColoredBox(
      color: p.background,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
            child: Row(
              children: [
                Image.asset(
                  'assets/images/mymovo-icon.png',
                  width: 36,
                  height: 36,
                  cacheWidth: (36 * MediaQuery.devicePixelRatioOf(context))
                      .round(),
                ),
                SizedBox(width: sp(3)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppBrandTitle(
                        style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                      ),
                      Semantics(
                        header: true,
                        child: BrandText(
                          title ?? l.vehiclesGarage,
                          style: tw(TwSize.xl, TwWeight.semibold, p.foreground),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final a in actions) ...[SizedBox(width: sp(3)), a],
              ],
            ),
          ),
          if (showPill)
            Padding(
              padding: EdgeInsets.fromLTRB(sp(4), 0, sp(4), sp(3)),
              child: Row(
                children: [
                  Expanded(
                    child: VehicleDropdown(
                      vehicles: vehicles,
                      selectedId: selectedId,
                      onSelect: (id, _) => onSelectVehicle!(id),
                    ),
                  ),
                  if (vehicleAccessory != null) ...[
                    SizedBox(width: sp(2)),
                    vehicleAccessory!,
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Legacy `MainTabsHeaderIcon`: a 40×40 rounded-xl elevated button.
class MainTabsHeaderIcon extends StatelessWidget {
  const MainTabsHeaderIcon({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressed(
      semanticLabel: label,
      onTap: onTap,
      child: Container(
        width: sp(10),
        height: sp(10),
        decoration: BoxDecoration(
          color: p.backgroundElevated,
          borderRadius: BorderRadius.circular(radiusXl),
        ),
        child: Icon(icon, size: 20, color: color ?? p.foreground),
      ),
    );
  }
}
