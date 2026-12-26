// The app mark as a tile: the two drums on the teal rounded square; below
// 48 px, the rolling drum alone, as the Logo board asks.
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
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: DrumMarkPainter(tile: true, small: size < 48),
      ),
    ),
  );
}
