// The app mark as a tile: the two drums on the rounded square; below 48 px,
// the rolling drum alone, as the Logo board asks. Coloured like the app
// icon of the current colour theme.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import 'brand_art.dart';

class BrandMarkTile extends ConsumerWidget {
  const BrandMarkTile({super.key, required this.size, this.semanticLabel});

  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(effectiveColorThemeProvider);
    return Semantics(
      image: semanticLabel != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: DrumMarkPainter(
            tile: true,
            small: size < 48,
            tileColor: theme.iconTile,
            plateColor: theme.iconPlate,
            letterColor: theme.iconTile,
          ),
        ),
      ),
    );
  }
}
