// Port of legacy-rn/src/components/fab.tsx. Place it in a Stack; it pins
// itself `bottom-8` and `right-6` (`left-6` in RTL, i.e. the end side).
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/theme.dart';
import 'tw.dart';

class Fab extends StatelessWidget {
  const Fab({
    super.key,
    required this.onTap,
    this.icon = Ionicons.add,
    this.label,
  });

  final VoidCallback onTap;
  final IconData icon;

  /// Accessible name; legacy leaves it unset.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return PositionedDirectional(
      end: sp(6),
      bottom: sp(8),
      child: Pressed(
        opacity: 0.9,
        semanticLabel: label,
        onTap: onTap,
        child: Container(
          width: sp(14),
          height: sp(14),
          decoration: BoxDecoration(
            color: p.brand,
            shape: BoxShape.circle,
            // A heavy black shadow reads as a dirty halo on light backgrounds.
            boxShadow: [
              BoxShadow(
                color: p.foreground.withValues(alpha: dark ? 0.35 : 0.14),
                blurRadius: dark ? 10 : 6,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, size: 28, color: p.onBrand),
        ),
      ),
    );
  }
}
