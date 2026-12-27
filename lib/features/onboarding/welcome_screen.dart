// Port of legacy-rn/src/app/onboarding/welcome.tsx: first-run welcome, or a
// returning-user variant when vehicles already exist.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/onboarding.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/brand_art.dart';
import '../../shared/widgets/brand_text.dart';
import '../../shared/widgets/onboarding.dart';
import '../../shared/widgets/tw.dart';

class OnboardingWelcomeScreen extends ConsumerStatefulWidget {
  const OnboardingWelcomeScreen({super.key});

  @override
  ConsumerState<OnboardingWelcomeScreen> createState() =>
      _OnboardingWelcomeScreenState();
}

class _OnboardingWelcomeScreenState
    extends ConsumerState<OnboardingWelcomeScreen>
    with SingleTickerProviderStateMixin, OnboardingEntrance {
  int? _vehicleCount;

  // Legacy: 600 ms `Animated.timing` with its default ease-in-out, no delay.
  @override
  Duration get entranceDuration => const Duration(milliseconds: 600);
  @override
  Duration get entranceDelay => Duration.zero;

  @override
  void initState() {
    super.initState();
    _count();
  }

  Future<void> _count() async {
    int count;
    try {
      count = (await VehicleRepository(
        ref.read(databaseProvider),
      ).all()).length;
    } catch (_) {
      count = 0;
    }
    if (mounted) setState(() => _vehicleCount = count);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final count = _vehicleCount;
    // While the count loads, render nothing to avoid a flash.
    if (count == null) return Scaffold(backgroundColor: p.background);
    final hasVehicles = count > 0;

    // Legacy holds each block hidden until 0.4 + index × 0.12, then fades
    // and lifts it in by the end.
    Widget reveal(int i, Widget child) => OnboardingReveal(
      animation: entrance,
      begin: 0.4 + i * 0.12,
      end: 1,
      offset: 16,
      curve: Curves.easeInOut,
      child: child,
    );

    // App UI design: the pillars as rows of one card, each with an icon
    // tile.
    Widget pillar(IconData icon, String text) => Padding(
      padding: EdgeInsets.all(sp(4)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: sp(4),
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: p.backgroundElevated,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: p.brand),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: BrandText(
                text,
                style: tw(TwSize.base, TwWeight.regular, p.foreground),
              ),
            ),
          ),
        ],
      ),
    );
    final top = MediaQuery.paddingOf(context).top;
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return Scaffold(
      backgroundColor: p.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Brand hero: the wordmark, the slogan and the car on hills.
            Container(
              height: top + 400,
              color: p.brand,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 230,
                    child: CustomPaint(painter: StoreHillsPainter()),
                  ),
                  Positioned(
                    left: 36,
                    right: 36,
                    bottom: 28,
                    child: reveal(
                      0,
                      AspectRatio(
                        aspectRatio:
                            StoreScene.carBounds.width /
                            StoreScene.carBounds.height,
                        child: Transform.flip(
                          flipX: !rtl,
                          child: CustomPaint(painter: StoreCarPainter()),
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: sp(7),
                    end: sp(7),
                    top: top + sp(14),
                    child: reveal(
                      0,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: sp(3),
                        children: [
                          Row(
                            spacing: sp(3),
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.asset(
                                  'assets/images/mymovo-icon.png',
                                  width: 56,
                                  height: 56,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              Text(
                                'myMovo',
                                style: tw(
                                  TwSize.x3l,
                                  TwWeight.bold,
                                  p.onBrand,
                                ).copyWith(fontSize: 44, height: 1),
                              ),
                            ],
                          ),
                          Text(
                            l.commonAppSlogan,
                            style: tw(TwSize.lg, TwWeight.semibold, p.onBrand),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(sp(6), sp(6), sp(6), sp(8)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: sp(5),
                children: [
                  reveal(
                    1,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: sp(3),
                      children: [
                        BrandText(
                          l.commonOnboardingWelcomeTitle,
                          style: tw(
                            TwSize.x3l,
                            TwWeight.bold,
                            p.foreground,
                          ).copyWith(fontSize: 30, height: 1.2),
                        ),
                        BrandText(
                          hasVehicles
                              ? l.commonOnboardingWelcomeReturningBody(count)
                              : l.commonOnboardingWelcomeIntro,
                          style: tw(
                            TwSize.base,
                            TwWeight.regular,
                            p.foreground,
                          ).copyWith(fontSize: 17, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                  reveal(
                    2,
                    Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          pillar(
                            Ionicons.lockClosedOutline,
                            l.commonOnboardingWelcomePrivacyBody,
                          ),
                          if (!hasVehicles) ...[
                            Container(height: 1, color: p.background),
                            pillar(
                              Ionicons.cloudOfflineOutline,
                              l.commonOnboardingWelcomeNoUploads,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  reveal(
                    3,
                    OnboardingButton(
                      label: hasVehicles
                          ? l.commonOnboardingWelcomeFinishAndEnterApp
                          : l.commonOnboardingWelcomeContinue,
                      onTap: () async {
                        if (!hasVehicles) {
                          context.push('/onboarding/language');
                          return;
                        }
                        final router = GoRouter.of(context);
                        await ref
                            .read(onboardingProvider.notifier)
                            .markComplete();
                        router.go('/');
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
