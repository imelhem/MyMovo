// Ports of legacy-rn/src/components/onboarding-skip-button.tsx and
// onboarding-feature-step.tsx, plus the staggered entrance the onboarding
// screens share (legacy `reveal(index)` over one `Animated.Value`).
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import 'tw.dart';
import '../../app/router.dart';

/// Owns the entrance animation of an onboarding screen.
mixin OnboardingEntrance<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  Duration get entranceDuration => const Duration(milliseconds: 420);
  Duration get entranceDelay => const Duration(milliseconds: 60);

  late final entrance = AnimationController(
    vsync: this,
    duration: entranceDuration,
  );

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(entranceDelay, () {
      if (mounted) entrance.forward();
    });
  }

  @override
  void dispose() {
    entrance.dispose();
    super.dispose();
  }
}

/// Fades and lifts [child] while [animation] crosses [begin]..[end]
/// (legacy `interpolate` with `extrapolate: 'clamp'`).
class OnboardingReveal extends StatelessWidget {
  const OnboardingReveal({
    super.key,
    required this.animation,
    required this.begin,
    required this.end,
    required this.offset,
    required this.child,
    this.curve = Curves.easeOutCubic,
  });

  final Animation<double> animation;
  final double begin;
  final double end;
  final double offset;
  final Curve curve;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = CurvedAnimation(
      parent: animation,
      curve: Interval(begin.clamp(0, 1), end.clamp(0, 1), curve: curve),
    );
    return AnimatedBuilder(
      animation: t,
      builder: (context, child) => Opacity(
        opacity: t.value,
        child: Transform.translate(
          offset: Offset(0, offset * (1 - t.value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Legacy `OnboardingSkipButton`: a quiet secondary action with a press
/// spring. [inline] is the compact header variant of the feature tour.
class OnboardingSkipButton extends StatefulWidget {
  const OnboardingSkipButton({
    super.key,
    required this.label,
    required this.onTap,
    this.hint,
    this.inline = false,
  });

  final String label;
  final String? hint;
  final VoidCallback onTap;
  final bool inline;

  @override
  State<OnboardingSkipButton> createState() => _OnboardingSkipButtonState();
}

class _OnboardingSkipButtonState extends State<OnboardingSkipButton> {
  var _down = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Text(
      widget.label,
      style: tw(TwSize.base, TwWeight.semibold, p.brand),
    );
    return Semantics(
      button: true,
      label: widget.label,
      hint: widget.hint,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        child: AnimatedScale(
          scale: _down ? 0.94 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutBack,
          child: Opacity(
            opacity: _down ? 0.7 : 1,
            child: widget.inline
                ? Container(
                    height: sp(10),
                    constraints: BoxConstraints(minWidth: sp(10)),
                    padding: EdgeInsets.symmetric(horizontal: sp(3)),
                    alignment: Alignment.center,
                    child: text,
                  )
                : SizedBox(
                    height: sp(11),
                    width: double.infinity,
                    child: Center(child: text),
                  ),
          ),
        ),
      ),
    );
  }
}

/// The brand (`bg-brand py-4 rounded-2xl`) or outlined (`border bg-card`)
/// full-width onboarding button.
class OnboardingButton extends StatelessWidget {
  const OnboardingButton({
    super.key,
    required this.label,
    required this.onTap,
    this.solid = true,
    this.semanticLabel,
  });

  final String label;
  final String? semanticLabel;
  final VoidCallback? onTap;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressed(
      onTap: onTap,
      opacity: 0.9,
      semanticLabel: semanticLabel ?? label,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: sp(4)),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: solid ? p.brand : p.card,
          border: solid ? null : Border.all(color: p.border),
          borderRadius: BorderRadius.circular(radius2xl),
        ),
        child: ExcludeSemantics(
          child: Text(
            label,
            style: tw(
              TwSize.base,
              TwWeight.semibold,
              solid ? p.onBrand : p.foreground,
            ),
          ),
        ),
      ),
    );
  }
}

/// The round back button of the onboarding headers.
class OnboardingBackButton extends StatelessWidget {
  const OnboardingBackButton({super.key, required this.onTap, this.size = 20});

  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Pressed(
      onTap: onTap,
      semanticLabel: AppLocalizations.of(context).commonBack,
      // App UI design: a rounded square on the card fill.
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          rtl ? Ionicons.chevronForward : Ionicons.chevronBack,
          size: size,
          color: p.foreground,
        ),
      ),
    );
  }
}

/// One step of the feature tour.
class OnboardingStep {
  const OnboardingStep({
    required this.path,
    required this.step,
    required this.icon,
    required this.title,
    required this.description,
  });

  final String path;
  final int step;
  final IconData icon;
  final String Function(AppLocalizations) title;
  final String Function(AppLocalizations) description;
}

const onboardingSteps = [
  OnboardingStep(
    path: '/onboarding/features/fuel',
    step: 1,
    icon: Ionicons.flame,
    title: _fuelTitle,
    description: _fuelBody,
  ),
  OnboardingStep(
    path: '/onboarding/features/expenses',
    step: 2,
    icon: Ionicons.cashOutline,
    title: _expensesTitle,
    description: _expensesBody,
  ),
  OnboardingStep(
    path: '/onboarding/features/maintenance',
    step: 3,
    icon: Ionicons.construct,
    title: _maintenanceTitle,
    description: _maintenanceBody,
  ),
  OnboardingStep(
    path: '/onboarding/features/checklists',
    step: 4,
    icon: Ionicons.checkboxOutline,
    title: _checklistsTitle,
    description: _checklistsBody,
  ),
  OnboardingStep(
    path: '/onboarding/features/reports',
    step: 5,
    icon: Ionicons.pieChartOutline,
    title: _reportsTitle,
    description: _reportsBody,
  ),
  OnboardingStep(
    path: '/onboarding/features/fleet',
    step: 6,
    icon: Ionicons.carOutline,
    title: _fleetTitle,
    description: _fleetBody,
  ),
];

String _fuelTitle(AppLocalizations l) => l.commonOnboardingFeaturesFuelTitle;
String _fuelBody(AppLocalizations l) =>
    l.commonOnboardingFeaturesFuelDescription;
String _expensesTitle(AppLocalizations l) =>
    l.commonOnboardingFeaturesExpensesTitle;
String _expensesBody(AppLocalizations l) =>
    l.commonOnboardingFeaturesExpensesDescription;
String _maintenanceTitle(AppLocalizations l) =>
    l.commonOnboardingFeaturesMaintenanceTitle;
String _maintenanceBody(AppLocalizations l) =>
    l.commonOnboardingFeaturesMaintenanceDescription;
String _checklistsTitle(AppLocalizations l) =>
    l.commonOnboardingFeaturesChecklistsTitle;
String _checklistsBody(AppLocalizations l) =>
    l.commonOnboardingFeaturesChecklistsDescription;
String _reportsTitle(AppLocalizations l) =>
    l.commonOnboardingFeaturesReportsTitle;
String _reportsBody(AppLocalizations l) =>
    l.commonOnboardingFeaturesReportsDescription;
String _fleetTitle(AppLocalizations l) => l.commonOnboardingFeaturesFleetTitle;
String _fleetBody(AppLocalizations l) =>
    l.commonOnboardingFeaturesFleetDescription;

/// Legacy `OnboardingFeatureStep` and the six `features/*` screens: icon,
/// title, copy, a progress bar that fills from the previous step, Back /
/// Next, and Skip (to vehicle setup) in the header corner.
class OnboardingFeatureStepScreen extends StatefulWidget {
  const OnboardingFeatureStepScreen({super.key, required this.step});

  final OnboardingStep step;

  @override
  State<OnboardingFeatureStepScreen> createState() =>
      _OnboardingFeatureStepScreenState();
}

class _OnboardingFeatureStepScreenState
    extends State<OnboardingFeatureStepScreen>
    with SingleTickerProviderStateMixin, OnboardingEntrance {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final total = onboardingSteps.length;
    final step = widget.step;
    final index = onboardingSteps.indexOf(step);
    final hasBack = step.step > 1;
    final isLast = index == total - 1;
    void back() => context.popOrHome();
    void next() => context.push(
      isLast ? '/onboarding/vehicle' : onboardingSteps[index + 1].path,
    );

    Widget reveal(int i, Widget child) => OnboardingReveal(
      animation: entrance,
      begin: i * 0.16,
      end: i * 0.16 + 0.62,
      offset: 16,
      child: child,
    );

    // The bar fills from the previous step to this one (520 ms vs 420).
    final from = (step.step - 1).clamp(0, total) / total;
    final to = step.step / total;
    final progress = CurvedAnimation(
      parent: entrance,
      curve: const Interval(0, 1, curve: Curves.easeOutCubic),
    );

    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: EdgeInsets.all(sp(6)),
                child: IntrinsicHeight(
                  child: Column(
                    spacing: sp(6),
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: sp(4)),
                        child: Stack(
                          children: [
                            Row(
                              children: [
                                if (hasBack)
                                  OnboardingBackButton(onTap: back)
                                else
                                  SizedBox(width: sp(10), height: sp(10)),
                                Expanded(
                                  child: Text(
                                    l
                                        .commonOnboardingFeaturesProgress(
                                          step.step,
                                          total,
                                        )
                                        .toUpperCase(),
                                    textAlign: TextAlign.center,
                                    style: tw(
                                      TwSize.xs,
                                      TwWeight.regular,
                                      p.foregroundMuted,
                                      wider: true,
                                    ),
                                  ),
                                ),
                                SizedBox(width: sp(10), height: sp(10)),
                              ],
                            ),
                            PositionedDirectional(
                              top: 0,
                              end: 0,
                              child: OnboardingSkipButton(
                                inline: true,
                                label: l.commonOnboardingFeaturesSkip,
                                hint: l.commonOnboardingFeaturesSkipHint,
                                // Legacy `router.replace`: this step gives
                                // way, the steps under it stay.
                                onTap: () => context.pushReplacement(
                                  '/onboarding/vehicle',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: sp(4)),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(9999),
                          child: Container(
                            height: sp(1.5),
                            color: p.backgroundElevated,
                            alignment: rtl
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: AnimatedBuilder(
                              animation: progress,
                              builder: (context, _) => FractionallySizedBox(
                                widthFactor:
                                    from + (to - from) * progress.value,
                                heightFactor: 1,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: p.brand,
                                    borderRadius: BorderRadius.circular(9999),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: sp(8)),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            spacing: sp(6),
                            children: [
                              reveal(
                                0,
                                Container(
                                  width: sp(28),
                                  height: sp(28),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: p.brand.withValues(alpha: 0.1),
                                    border: Border.all(
                                      color: p.brand.withValues(alpha: 0.2),
                                    ),
                                    borderRadius: BorderRadius.circular(40),
                                  ),
                                  child: Icon(
                                    step.icon,
                                    size: 56,
                                    color: p.brand,
                                  ),
                                ),
                              ),
                              reveal(
                                1,
                                SizedBox(
                                  width: double.infinity,
                                  child: Text(
                                    step.title(l),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: tw(
                                      TwSize.x3l,
                                      TwWeight.bold,
                                      p.foreground,
                                    ).copyWith(height: 1.25),
                                  ),
                                ),
                              ),
                              reveal(
                                2,
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: sp(6),
                                  ),
                                  child: Text(
                                    step.description(l),
                                    maxLines: 4,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: tw(
                                      TwSize.sm,
                                      TwWeight.regular,
                                      p.foregroundMuted,
                                    ).copyWith(height: sp(7) / TwSize.sm.size),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: sp(4)),
                        child: Column(
                          spacing: sp(3),
                          children: [
                            if (hasBack)
                              OnboardingButton(
                                label: l.commonBack,
                                solid: false,
                                onTap: back,
                              ),
                            OnboardingButton(
                              label: isLast
                                  ? l.commonOnboardingFeaturesFinish
                                  : l.commonNext,
                              onTap: next,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
