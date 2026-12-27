// Port of legacy-rn/src/app/onboarding/language.tsx.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/onboarding.dart';
import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/language_selector.dart';
import '../../shared/widgets/onboarding.dart';
import '../../shared/widgets/tw.dart';
import '../../app/router.dart';

class OnboardingLanguageScreen extends ConsumerStatefulWidget {
  const OnboardingLanguageScreen({super.key});

  @override
  ConsumerState<OnboardingLanguageScreen> createState() =>
      _OnboardingLanguageScreenState();
}

class _OnboardingLanguageScreenState
    extends ConsumerState<OnboardingLanguageScreen>
    with SingleTickerProviderStateMixin, OnboardingEntrance {
  void _back() {
    if (context.canPop()) {
      context.popOrHome();
    } else {
      context.go('/onboarding/welcome');
    }
  }

  /// Skips the rest of the setup and drops the user into the app.
  Future<void> _skip() async {
    final router = GoRouter.of(context);
    await ref.read(onboardingProvider.notifier).markComplete();
    router.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    Widget reveal(int i, Widget child) => OnboardingReveal(
      animation: entrance,
      begin: i * 0.12,
      end: i * 0.12 + 0.52,
      offset: 12,
      child: child,
    );

    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            reveal(
              0,
              Padding(
                padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(2)),
                child: Row(
                  spacing: sp(3),
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l.commonOnboardingLanguageTitle,
                          style: tw(
                            TwSize.x2l,
                            TwWeight.bold,
                            p.foreground,
                          ).copyWith(fontSize: 28),
                        ),
                      ),
                    ),
                    OnboardingBackButton(onTap: _back, size: 22),
                  ],
                ),
              ),
            ),
            Expanded(
              // Five children: build them all, so the skip link is always
              // there.
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(16)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    reveal(
                      1,
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: sp(4)),
                        child: Text(
                          l.commonOnboardingLanguageSubtitle,
                          style: tw(
                            TwSize.base,
                            TwWeight.regular,
                            p.foreground,
                          ).copyWith(fontSize: 17),
                        ),
                      ),
                    ),
                    SizedBox(height: sp(4)),
                    reveal(
                      2,
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: sp(4)),
                        child: const LanguageSelector(),
                      ),
                    ),
                    SizedBox(height: sp(4)),
                    reveal(
                      3,
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: sp(4)),
                        child: OnboardingButton(
                          label: l.commonOnboardingLanguageContinue,
                          onTap: () => context.push(onboardingSteps.first.path),
                        ),
                      ),
                    ),
                    SizedBox(height: sp(4)),
                    reveal(
                      4,
                      OnboardingSkipButton(
                        label: l.commonOnboardingLanguageSkip,
                        hint: l.commonOnboardingLanguageSkipHint,
                        onTap: _skip,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
