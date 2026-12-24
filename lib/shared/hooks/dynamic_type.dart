// Port of legacy-rn/src/hooks/useDynamicType.ts. Flutter already scales text
// by the system font size; these helpers only cap it where legacy did.
import 'package:material_ui/material_ui.dart';

/// Legacy `useScaledFontSize`: the font size that renders at
/// `clamp(base × scale, min, max)` once the text scaler is applied.
double scaledFontSize(
  BuildContext context,
  double base, {
  double min = 10,
  double max = 32,
  bool allowScalingDown = true,
}) {
  final scaler = MediaQuery.textScalerOf(context);
  var rendered = scaler.scale(base);
  if (!allowScalingDown && rendered < base) rendered = base;
  final capped = rendered.clamp(min, max);
  return capped / scaler.scale(1);
}

/// Legacy `useScaledSpacing`: spacing grows at half the text scale.
double scaledSpacing(BuildContext context, double base) {
  final scale = MediaQuery.textScalerOf(context).scale(1);
  return (base * (1 + (scale - 1) * 0.5)).roundToDouble();
}
