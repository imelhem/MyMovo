// Port of legacy-rn/src/components/reports/reveal.tsx: one shared 0→1
// progress drives every section's entrance; each section fades and rises
// 12px over its own overlapping window.
import 'package:material_ui/material_ui.dart';

/// Share of the progress each section's window occupies.
const _window = 0.5;

class Reveal extends StatelessWidget {
  const Reveal({
    super.key,
    required this.progress,
    required this.index,
    required this.total,
    required this.child,
  });

  final Animation<double> progress;
  final int index;
  final int total;
  final Widget child;

  /// This section's 0→1 within the shared progress.
  static double local(double progress, int index, int total) {
    final start = total <= 1 ? 0.0 : index / total * _window;
    return ((progress - start) / _window).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: progress,
    child: child,
    builder: (context, child) {
      final t = local(progress.value, index, total);
      return Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - t)),
          child: child,
        ),
      );
    },
  );
}
