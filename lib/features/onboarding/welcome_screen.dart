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

    Widget pillar(IconData icon, Color iconColor, Color circle, String text) =>
        Container(
          padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
          decoration: BoxDecoration(
            color: p.card,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(radius2xl),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: sp(4),
            children: [
              Container(
                margin: EdgeInsets.only(top: sp(0.5)),
                width: sp(6),
                height: sp(6),
                // Legacy's circle has no centring classes: the glyph sits at
                // its top-start corner.
                alignment: AlignmentDirectional.topStart,
                decoration: BoxDecoration(
                  color: circle,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              Expanded(
                child: BrandText(
                  text,
                  style: tw(
                    TwSize.sm,
                    TwWeight.regular,
                    p.foreground,
                  ).copyWith(height: sp(6) / TwSize.sm.size),
                ),
              ),
            ],
          ),
        );

    final privacy = pillar(
      Ionicons.lockClosed,
      p.brand,
      p.brand.withValues(alpha: 0.1),
      l.commonOnboardingWelcomePrivacyBody,
    );

    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: EdgeInsets.all(sp(8)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: sp(8),
                  children: [
                    reveal(
                      0,
                      ClipRRect(
                        borderRadius: BorderRadius.circular(52),
                        child: Image.asset(
                          'assets/images/mymovo-icon.png',
                          width: 100,
                          height: 100,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    reveal(
                      1,
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: sp(4)),
                        child: Column(
                          spacing: sp(4),
                          children: [
                            BrandText(
                              l.commonOnboardingWelcomeTitle,
                              textAlign: TextAlign.center,
                              style: tw(
                                TwSize.x3l,
                                TwWeight.bold,
                                p.foreground,
                              ).copyWith(height: 1.25),
                            ),
                            BrandText(
                              hasVehicles
                                  ? l.commonOnboardingWelcomeReturningBody(
                                      count,
                                    )
                                  : l.commonOnboardingWelcomeIntro,
                              textAlign: TextAlign.center,
                              style: tw(
                                TwSize.base,
                                TwWeight.regular,
                                p.foregroundMuted,
                              ).copyWith(height: sp(8) / TwSize.base.size),
                            ),
                          ],
                        ),
                      ),
                    ),
                    reveal(
                      2,
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: sp(8)),
                        child: Column(
                          spacing: sp(4),
                          children: [
                            privacy,
                            if (!hasVehicles)
                              pillar(
                                Ionicons.cloudOfflineOutline,
                                p.foregroundMuted,
                                p.backgroundElevated,
                                l.commonOnboardingWelcomeNoUploads,
                              ),
                          ],
                        ),
                      ),
                    ),
                    reveal(
                      3,
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: sp(8)),
                        child: OnboardingButton(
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
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
