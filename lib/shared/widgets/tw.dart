// The legacy NativeWind type scale and weights, so ported widgets can say
// `tw(TwSize.sm, TwWeight.semibold, color)` for `text-sm font-sans-semibold`.
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// NativeWind's native `rem` is 14px (react-native-css-interop), not the
/// web's 16: every rem class (text sizes, spacing, radii) renders at 0.875×
/// its Tailwind docs value. Arbitrary `[Npx]` classes and RN style/prop
/// numbers (icon `size`, inline `style`) are plain pixels.
const twRem = 14.0;

/// Tailwind spacing units (`p-3`, `gap-2.5`, `h-14`...): 0.25rem each.
double sp(num units) => units * twRem / 4;

/// Tailwind `text-*` sizes with their default line heights, in rem; the
/// `px*` entries are arbitrary `text-[Npx]` classes (no line height).
enum TwSize {
  px10(10, null),
  px11(11, null),
  px13(13, null),
  xs(0.75 * twRem, 1 * twRem),
  sm(0.875 * twRem, 1.25 * twRem),
  px15(15, null),
  base(1 * twRem, 1.5 * twRem),
  lg(1.125 * twRem, 1.75 * twRem),
  xl(1.25 * twRem, 1.75 * twRem),
  x2l(1.5 * twRem, 2 * twRem),
  x3l(1.875 * twRem, 2.25 * twRem),
  x4l(2.25 * twRem, 2.5 * twRem);

  const TwSize(this.size, this.lineHeight);
  final double size;
  final double? lineHeight;
}

/// `font-sans`, `font-sans-medium`, `font-sans-semibold`, `font-sans-bold`.
enum TwWeight {
  regular(FontWeight.w400),
  medium(FontWeight.w500),
  semibold(FontWeight.w600),
  bold(FontWeight.w700);

  const TwWeight(this.weight);
  final FontWeight weight;
}

/// A legacy text class. [mono] is `font-mono-*` (FiraCode, tabular digits);
/// [wider] is `tracking-wider` (0.05em). Large mono figures (`text-2xl` and
/// up, not [wider]) take the brand's tight tracking, [Figures.figure].
TextStyle tw(
  TwSize size,
  TwWeight weight,
  Color color, {
  bool mono = false,
  bool wider = false,
  TextDecoration? decoration,
}) {
  final style = TextStyle(
    fontFamily: sansFont,
    fontFamilyFallback: const [arabicFont],
    fontSize: size.size,
    height: switch (size.lineHeight) {
      final h? => h / size.size,
      null => null,
    },
    fontWeight: weight.weight,
    color: color,
    letterSpacing: wider ? size.size * 0.05 : null,
    decoration: decoration,
    decorationColor: color,
  );
  if (!mono) return style;
  return !wider && size.size >= TwSize.x2l.size ? style.figure : style.mono;
}

/// `rounded-lg`, `rounded-xl`, `rounded-2xl`, `rounded-3xl` (rem based).
const radiusMd = 0.375 * twRem;
const radiusLg = 0.5 * twRem;
const radiusXl = 0.75 * twRem;
const radius2xl = 1 * twRem;
const radius3xl = 1.5 * twRem;

/// `active:opacity-*` press feedback over any child.
class Pressed extends StatefulWidget {
  const Pressed({
    super.key,
    required this.child,
    required this.onTap,
    this.opacity = 0.7,
    this.semanticLabel,
    this.button = true,
    this.onLongPress,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double opacity;
  final String? semanticLabel;
  final bool button;

  @override
  State<Pressed> createState() => _PressedState();
}

class _PressedState extends State<Pressed> {
  var _down = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: widget.button,
    label: widget.semanticLabel,
    enabled: widget.onTap != null,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      onTapDown: widget.onTap == null
          ? null
          : (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onLongPressEnd: widget.onLongPress == null
          ? null
          : (_) => setState(() => _down = false),
      child: Opacity(opacity: _down ? widget.opacity : 1, child: widget.child),
    ),
  );
}
