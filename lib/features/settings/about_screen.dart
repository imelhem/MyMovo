// Port of legacy-rn/src/app/about.tsx: the app card, the short privacy
// story and the link to the full policy.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_version.dart';
import '../../app/ionicons.dart';
import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/app_footer.dart';
import '../../shared/widgets/brand_text.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/tw.dart';

/// Legacy `HIGHLIGHTS`, in reading order.
List<(IconData, String, String)> _highlights(AppLocalizations l) => [
  (
    Ionicons.phonePortraitOutline,
    l.aboutHighlightsLocalTitle,
    l.aboutHighlightsLocalBody,
  ),
  (
    Ionicons.cloudOfflineOutline,
    l.aboutHighlightsNoCollectionTitle,
    l.aboutHighlightsNoCollectionBody,
  ),
  (
    Ionicons.personRemoveOutline,
    l.aboutHighlightsNoAccountsTitle,
    l.aboutHighlightsNoAccountsBody,
  ),
  (
    Ionicons.shieldCheckmarkOutline,
    l.aboutHighlightsNoTrackingTitle,
    l.aboutHighlightsNoTrackingBody,
  ),
];

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final version = ref.watch(appVersionProvider).value ?? '0.0.0';
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final muted = tw(TwSize.sm, TwWeight.regular, p.foregroundMuted);
    final card = BoxDecoration(
      color: p.card,
      border: Border.all(color: p.border),
      borderRadius: BorderRadius.circular(radius3xl),
    );

    Widget iconTile(IconData icon) => Container(
      width: sp(10),
      height: sp(10),
      decoration: BoxDecoration(
        color: p.backgroundElevated,
        borderRadius: BorderRadius.circular(radiusXl),
      ),
      child: Icon(icon, size: 20, color: p.brand),
    );

    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sp(4)),
              child: ScreenHeader(title: l.aboutTitle, backTo: '/settings'),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(8)),
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: sp(4),
                      vertical: sp(6),
                    ),
                    decoration: card,
                    child: Column(
                      spacing: sp(2),
                      children: [
                        Container(
                          width: sp(16),
                          height: sp(16),
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: p.backgroundElevated,
                            borderRadius: BorderRadius.circular(radius2xl),
                          ),
                          child: Image.asset(
                            'assets/images/mymovo-icon.png',
                            width: 64,
                            height: 64,
                          ),
                        ),
                        AppBrandTitle(
                          style: tw(TwSize.x2l, TwWeight.bold, p.foreground),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: sp(4)),
                          child: BrandText(
                            l.commonAppSlogan.toUpperCase(),
                            textAlign: TextAlign.center,
                            style: tw(
                              TwSize.xs,
                              TwWeight.medium,
                              p.foregroundMuted,
                              wider: true,
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: sp(2)),
                          child: BrandText(
                            l.aboutTagline,
                            textAlign: TextAlign.center,
                            style: muted,
                          ),
                        ),
                        Container(
                          margin: EdgeInsets.only(top: sp(1)),
                          padding: EdgeInsets.symmetric(
                            horizontal: sp(3),
                            vertical: sp(1),
                          ),
                          decoration: BoxDecoration(
                            color: p.backgroundElevated,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: BrandText(
                            l.settingsRowsVersion(version),
                            style: tw(
                              TwSize.xs,
                              TwWeight.regular,
                              p.foregroundMuted,
                              mono: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: sp(5)),
                  Padding(
                    padding: EdgeInsets.fromLTRB(sp(2), 0, sp(2), sp(2)),
                    child: Semantics(
                      header: true,
                      child: BrandText(
                        l.aboutSectionsPrivacy.toUpperCase(),
                        style: tw(
                          TwSize.xs,
                          TwWeight.medium,
                          p.foregroundMuted,
                          wider: true,
                        ),
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: sp(3),
                      vertical: sp(2),
                    ),
                    decoration: card,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: sp(1),
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            sp(2),
                            sp(2),
                            sp(2),
                            sp(1),
                          ),
                          child: BrandText(
                            l.aboutHighlightsIntro,
                            style: muted,
                          ),
                        ),
                        for (final (icon, title, body) in _highlights(l))
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: sp(2),
                              vertical: sp(3),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: sp(3),
                              children: [
                                iconTile(icon),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: sp(0.5),
                                    children: [
                                      BrandText(
                                        title,
                                        style: tw(
                                          TwSize.base,
                                          TwWeight.medium,
                                          p.foreground,
                                        ),
                                      ),
                                      BrandText(body, style: muted),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Semantics(
                          button: true,
                          child: Pressed(
                            opacity: 0.7,
                            onTap: () => context.push('/privacy'),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: sp(2),
                                vertical: sp(3),
                              ),
                              child: Row(
                                spacing: sp(3),
                                children: [
                                  iconTile(Ionicons.documentTextOutline),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        BrandText(
                                          l.aboutRowsPrivacyPolicy,
                                          style: tw(
                                            TwSize.base,
                                            TwWeight.medium,
                                            p.foreground,
                                          ),
                                        ),
                                        BrandText(
                                          l.aboutRowsPrivacyPolicyHint,
                                          style: muted,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    rtl
                                        ? Ionicons.chevronBack
                                        : Ionicons.chevronForward,
                                    size: 18,
                                    color: p.foregroundMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const AppFooter(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
