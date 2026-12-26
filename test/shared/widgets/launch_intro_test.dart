import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/shared/widgets/brand_art.dart';
import 'package:mymovo/shared/widgets/launch_intro.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    bool enabled = true,
    bool reducedMotion = false,
  }) async {
    if (reducedMotion) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [launchIntroProvider.overrideWithValue(enabled)],
        child: const MaterialApp(
          home: LaunchIntro(
            child: Text('garage', textDirection: TextDirection.ltr),
          ),
        ),
      ),
    );
  }

  Finder intro() => find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter is StoreCarPainter,
  );

  testWidgets('plays over the first screen, then leaves only the app', (
    tester,
  ) async {
    await pump(tester);
    expect(intro(), findsOneWidget);
    expect(find.text('garage'), findsOneWidget);
    await tester.pump(LaunchIntro.duration ~/ 2);
    expect(intro(), findsOneWidget);
    await tester.pumpAndSettle();
    expect(intro(), findsNothing);
    expect(find.text('garage'), findsOneWidget);
  });

  testWidgets('a tap skips to the end', (tester) async {
    await pump(tester);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tapAt(const Offset(10, 10));
    await tester.pump(); // the skip animation starts on this frame
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(intro(), findsNothing);
  });

  testWidgets('reduced motion shows the app straight away', (tester) async {
    await pump(tester, reducedMotion: true);
    expect(intro(), findsNothing);
  });

  testWidgets('off unless the app turns it on (tests, previews)', (
    tester,
  ) async {
    await pump(tester, enabled: false);
    expect(intro(), findsNothing);
  });

  test('the brand paths read to the geometry of the boards', () {
    // Two-drum mark: rings 64 apart (y 51 and -13); the "M" and the
    // resting ring inside a drum; both drums on the plate.
    expect(DrumMark.pitch, 51 - (-13));
    final drum = Offset.zero & DrumMark.drumBox;
    final m = DrumMark.m.getBounds();
    expect(drum.contains(m.topLeft) && drum.contains(m.bottomRight), isTrue);
    final ring = Rect.fromCenter(
      center: DrumMark.ringCenter,
      width: DrumMark.ringRadii.width * 2 + DrumMark.ringWidth,
      height: DrumMark.ringRadii.height * 2 + DrumMark.ringWidth,
    );
    expect(drum.contains(ring.topLeft), isTrue);
    expect(drum.contains(ring.bottomRight), isTrue);
    for (final at in [DrumMark.mAt, DrumMark.oAt]) {
      final placed = Rect.fromLTWH(
        at.dx,
        at.dy,
        DrumMark.drumBox.width * DrumMark.scale,
        DrumMark.drumBox.height * DrumMark.scale,
      );
      expect(DrumMark.plate.contains(placed.topLeft), isTrue);
      expect(DrumMark.plate.inflate(0.01).contains(placed.bottomRight), isTrue);
    }
    // The car body sits inside the Play Store board's car box.
    final body = StoreScene.body.getBounds();
    expect(StoreScene.carBounds.inflate(1).contains(body.topLeft), isTrue);
    expect(StoreScene.carBounds.inflate(1).contains(body.bottomRight), isTrue);
  });
}
