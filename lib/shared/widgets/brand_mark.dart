// The app mark as a tile: the rolling odometer on its teal rounded square.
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
      child: CustomPaint(painter: OdometerMarkPainter(tile: true)),
    ),
  );
}
