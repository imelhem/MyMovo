// The app mark as a tile: white on brand teal, the Logo board's corner
// radius (38/168), and the compact mark below 48 px as the board asks.
import 'package:material_ui/material_ui.dart';

import 'brand_art.dart';

class BrandMarkTile extends StatelessWidget {
  const BrandMarkTile({super.key, required this.size, this.semanticLabel});

  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    image: semanticLabel != null,
    label: semanticLabel,
    excludeSemantics: true,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: BrandColors.teal,
        borderRadius: BorderRadius.circular(size * 38 / 168),
      ),
      child: CustomPaint(painter: BrandMarkPainter(compact: size < 48)),
    ),
  );
}
