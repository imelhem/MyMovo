// The legacy primary action: `min-h-12 flex-row items-center gap-2
// rounded-2xl bg-brand px-6 py-3.5`, icon 22, `text-base` semibold.
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'tw.dart';

class BrandButton extends StatelessWidget {
  const BrandButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressed(
      opacity: 0.9,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: sp(12)),
        padding: EdgeInsets.symmetric(horizontal: sp(6), vertical: sp(3.5)),
        decoration: BoxDecoration(
          color: p.brand,
          borderRadius: BorderRadius.circular(radius2xl),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: p.onBrand),
            SizedBox(width: sp(2)),
            Text(label, style: tw(TwSize.base, TwWeight.semibold, p.onBrand)),
          ],
        ),
      ),
    );
  }
}
