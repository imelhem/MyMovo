// Ports of legacy-rn/src/components/screen-header.tsx and
// header-icon-button.tsx: the one header every pushed screen uses.
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/theme.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../hooks/dynamic_type.dart';
import 'tw.dart';
import 'vehicle_dropdown.dart';
import '../../app/router.dart';

/// A 44pt icon button; App UI design: a rounded square on the card fill.
class HeaderIconButton extends StatelessWidget {
  const HeaderIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.size = 22,
    this.color,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double size;
  final Color? color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      selected: selected ? true : null,
      child: Pressed(
        opacity: 0.7,
        semanticLabel: label,
        onTap: onTap,
        child: Container(
          width: sp(11),
          height: sp(11),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            size: size,
            color: color ?? (selected ? p.brand : p.foreground),
          ),
        ),
      ),
    );
  }
}

/// App UI design: the header's "+ Add" button, on the brand fill; it takes
/// the place of the legacy floating button.
class HeaderAddButton extends StatelessWidget {
  const HeaderAddButton({
    super.key,
    required this.onTap,
    this.label,
    this.semanticLabel,
  });

  final VoidCallback onTap;

  /// A fuller name for screen readers ("New driver"); defaults to [label].
  final String? semanticLabel;

  /// Defaults to "Add".
  final String? label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = label ?? AppLocalizations.of(context).commonAdd;
    return Pressed(
      opacity: 0.85,
      semanticLabel: semanticLabel ?? text,
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: p.brand,
          borderRadius: BorderRadius.circular(14),
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Icon(Ionicons.add, size: 20, color: p.onBrand),
              Text(
                text,
                style: tw(
                  TwSize.base,
                  TwWeight.medium,
                  p.onBrand,
                ).copyWith(fontSize: 15),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Back button, title (and subtitle), trailing [actions]; the vehicle pill
/// goes on its own row below when [selectedId] is one of [vehicles].
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    this.title,
    this.screenLabel,
    this.subtitle,
    this.backTo,
    this.vehicles,
    this.selectedId,
    this.onSelectVehicle,
    this.leading,
    this.actions = const [],
  });

  final String? title;

  /// A hidden heading for screen readers when there is no visible [title].
  final String? screenLabel;
  final String? subtitle;

  /// Shows the back button; where it goes when nothing is below on the stack.
  final String? backTo;
  final List<Vehicle>? vehicles;
  final int? selectedId;
  final ValueChanged<int>? onSelectVehicle;
  final Widget? leading;
  final List<Widget> actions;

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.popOrHome();
    } else {
      context.go(backTo ?? '/settings');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final showPill =
        vehicles != null &&
        onSelectVehicle != null &&
        vehicles!.any((v) => v.id == selectedId);
    final hasVisible =
        title != null ||
        backTo != null ||
        leading != null ||
        actions.isNotEmpty;
    // Legacy `useScaledFontSize(24, { max: 28 })` and `(12, { max: 15 })`.
    double scaled(double base, double max) =>
        scaledFontSize(context, base, max: max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (screenLabel != null && title == null)
          Semantics(
            header: true,
            label: screenLabel,
            child: const SizedBox.shrink(),
          ),
        if (hasVisible)
          Padding(
            padding: EdgeInsets.only(top: sp(4), bottom: sp(2)),
            child: Row(
              spacing: sp(2),
              children: [
                if (backTo != null)
                  HeaderIconButton(
                    icon: rtl ? Ionicons.chevronForward : Ionicons.chevronBack,
                    label: l.commonBack,
                    onTap: () => _back(context),
                  ),
                ?leading,
                if (title != null)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            title!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tw(
                              TwSize.px11,
                              TwWeight.bold,
                              p.foreground,
                            ).copyWith(fontSize: scaled(26, 30)),
                          ),
                        ),
                        if (subtitle != null && subtitle!.isNotEmpty)
                          Text(
                            subtitle!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: tw(
                              TwSize.px11,
                              TwWeight.regular,
                              p.foreground,
                            ).copyWith(fontSize: scaled(15, 18)),
                          ),
                      ],
                    ),
                  )
                else if (actions.isNotEmpty)
                  const Spacer(),
                ...actions,
              ],
            ),
          ),
        if (showPill)
          Padding(
            padding: EdgeInsets.only(bottom: sp(3)),
            child: VehicleDropdown(
              vehicles: vehicles!,
              selectedId: selectedId,
              onSelect: (id, _) => onSelectVehicle!(id),
            ),
          ),
      ],
    );
  }
}
