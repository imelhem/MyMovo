// The launch intro: the brand mark draws itself, the needle sweeps up
// through the gauge, and the Play Store car drives in over the hills, then
// the intro fades into the app. Plays once per cold start, over whatever
// the first screen is. A tap skips it; reduced motion turns it off.
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'brand_art.dart';

/// True only in the real app (bootstrap overrides it), so widget tests never
/// have an overlay over the screen they test.
final launchIntroProvider = Provider<bool>((ref) => false);

class LaunchIntro extends ConsumerStatefulWidget {
  const LaunchIntro({super.key, required this.child});

  final Widget child;

  static const duration = Duration(milliseconds: 1700);

  @override
  ConsumerState<LaunchIntro> createState() => _LaunchIntroState();
}

class _LaunchIntroState extends ConsumerState<LaunchIntro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: LaunchIntro.duration)
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) setState(() => _done = true);
        });
  var _done = false;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!ref.read(launchIntroProvider) ||
        MediaQuery.disableAnimationsOf(context)) {
      _done = true;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _skip() {
    if (_c.value < 0.82) {
      _c.animateTo(1, duration: const Duration(milliseconds: 220));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _skip,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => _IntroScene(t: _c.value),
          ),
        ),
      ],
    );
  }
}

/// [t] runs 0–1 over [LaunchIntro.duration].
class _IntroScene extends StatelessWidget {
  const _IntroScene({required this.t});

  final double t;

  /// [t] mapped to 0–1 over [a]–[b], eased with [curve].
  double _seg(double a, double b, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final fade = 1 - _seg(0.82, 1, Curves.easeIn);
    final drive = _seg(0.16, 0.74);
    // The native splash shows the finished mark, centred, so the intro starts
    // there: the needle drops back to the bottom of the gauge, then sweeps
    // up through it to rest, overshooting a little like a real gauge.
    const low = math.pi * 3 / 4;
    const rest = BrandMark.restAngle + 2 * math.pi;
    final drop = _seg(0, 0.16, Curves.easeInCubic);
    final sweep = _seg(0.18, 0.6, Curves.easeOutBack);
    final needle = sweep > 0
        ? low + (rest - low) * sweep
        : BrandMark.restAngle +
              (low - 2 * math.pi - BrandMark.restAngle) * drop;
    // Same size as the splash icon (Android 12: a 192 dp icon box).
    final markSize = math.min(192.0, size.shortestSide * 0.5);
    final carWidth = math.min(size.width * 0.62, 340.0);
    final carHeight =
        carWidth * StoreScene.carBounds.height / StoreScene.carBounds.width;
    final hillsHeight = math.min(size.height * 0.24, 220.0);
    // The front hill's top edge is at 16% of the hills band; the car's
    // wheels (board y 444) touch it.
    final groundY = size.height - hillsHeight * 0.84;
    final wheelBottom = carHeight * (444 - 254) / 192;
    final carRestX = (size.width - carWidth) / 2;
    final carX = -carWidth + (carRestX + carWidth) * drive;
    final wordmark = _seg(0.4, 0.62);
    return Opacity(
      opacity: fade,
      child: ColoredBox(
        color: BrandColors.teal,
        child: DefaultTextStyle(
          style: const TextStyle(decoration: TextDecoration.none),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: hillsHeight,
                child: CustomPaint(painter: StoreHillsPainter()),
              ),
              Positioned(
                left: carX,
                top: groundY - wheelBottom,
                width: carWidth,
                height: carHeight,
                child: CustomPaint(
                  painter: StoreCarPainter(
                    wheelTurn: drive * 14 * math.pi,
                    bounce: drive < 1 ? math.sin(t * 60) * 2.5 : 0,
                  ),
                ),
              ),
              Center(
                child: SizedBox.square(
                  dimension: markSize,
                  child: CustomPaint(painter: BrandMarkPainter(needle: needle)),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: size.height / 2 + markSize * 0.36,
                child: Opacity(
                  opacity: wordmark,
                  child: Transform.translate(
                    offset: Offset(0, 12 * (1 - wordmark)),
                    child: Text.rich(
                      const TextSpan(
                        children: [
                          TextSpan(text: 'my'),
                          TextSpan(
                            text: 'Movo',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontFamily: sansFont,
                        fontWeight: FontWeight.w400,
                        fontSize: markSize * 0.22,
                        letterSpacing: -0.02 * markSize * 0.22,
                        color: const Color(0xFFFFFFFF),
                        height: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
