// Port of legacy-rn/src/app/privacy.tsx: the full privacy policy. Section
// order lives here, not in the locale files, so a translator cannot reorder
// the policy.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/ads/ads.dart';
import '../../core/platform/ads/ad_widgets.dart';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/app_footer.dart';
import '../../shared/widgets/brand_text.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/tw.dart';

/// Legacy `POLICY_SECTIONS`, in order: (title, body).
List<(String, String)> policySections(AppLocalizations l) => [
  (l.aboutPolicySectionsSummaryTitle, l.aboutPolicySectionsSummaryBody),
  (l.aboutPolicySectionsWhereTitle, l.aboutPolicySectionsWhereBody),
  (l.aboutPolicySectionsCollectionTitle, l.aboutPolicySectionsCollectionBody),
  (l.aboutPolicySectionsNoTrackingTitle, l.aboutPolicySectionsNoTrackingBody),
  (l.aboutPolicySectionsAccessTitle, l.aboutPolicySectionsAccessBody),
  (l.aboutPolicySectionsPhotosTitle, l.aboutPolicySectionsPhotosBody),
  (
    l.aboutPolicySectionsNotificationsTitle,
    l.aboutPolicySectionsNotificationsBody,
  ),
  (l.aboutPolicySectionsPurchasesTitle, l.aboutPolicySectionsPurchasesBody),
  (l.aboutPolicySectionsBackupsTitle, l.aboutPolicySectionsBackupsBody),
  (l.aboutPolicySectionsPermissionsTitle, l.aboutPolicySectionsPermissionsBody),
  (l.aboutPolicySectionsDeletionTitle, l.aboutPolicySectionsDeletionBody),
  (l.aboutPolicySectionsMultiDeviceTitle, l.aboutPolicySectionsMultiDeviceBody),
  (l.aboutPolicySectionsChildrenTitle, l.aboutPolicySectionsChildrenBody),
  (l.aboutPolicySectionsChangesTitle, l.aboutPolicySectionsChangesBody),
];

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sp(4)),
              child: ScreenHeader(
                title: l.aboutPolicyTitle,
                backTo: '/settings',
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(8)),
                children: [
                  BrandText(
                    l.aboutPolicyIntro,
                    style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                  ),
                  Consumer(
                    builder: (context, ref, _) =>
                        ref.watch(adsProvider).privacyOptionsRequired
                        ? Padding(
                            padding: EdgeInsets.only(top: sp(4)),
                            child: const AdPrivacyOptions(),
                          )
                        : const SizedBox.shrink(),
                  ),
                  for (final (title, body) in policySections(l)) ...[
                    SizedBox(height: sp(4)),
                    Container(
                      padding: EdgeInsets.all(sp(4)),
                      decoration: BoxDecoration(
                        color: p.card,
                        border: Border.all(color: p.border),
                        borderRadius: BorderRadius.circular(radius3xl),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: sp(2),
                        children: [
                          Semantics(
                            header: true,
                            child: BrandText(
                              title,
                              style: tw(
                                TwSize.base,
                                TwWeight.semibold,
                                p.foreground,
                              ),
                            ),
                          ),
                          BrandText(
                            body,
                            style: tw(
                              TwSize.sm,
                              TwWeight.regular,
                              p.foregroundMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  SizedBox(height: sp(4)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: sp(2)),
                    child: Text(
                      l.aboutPolicyEffectiveDate,
                      textAlign: TextAlign.center,
                      style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
                    ),
                  ),
                ],
              ),
            ),
            // Legacy puts the footer outside the scroll view.
            const AppFooter(),
          ],
        ),
      ),
    );
  }
}
