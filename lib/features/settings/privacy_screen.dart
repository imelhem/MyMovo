// Port of legacy-rn/src/app/privacy.tsx: the full privacy policy. Section
// order lives here, not in the locale files, so a translator cannot reorder
// the policy.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/ads/ads.dart';
import '../../core/platform/ads/ad_widgets.dart';

import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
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
                  // App UI design: the summary as a brand hero, then the
                  // sections as an index whose rows open in place.
                  Builder(
                    builder: (context) {
                      final (title, body) = policySections(l).first;
                      return Container(
                        padding: EdgeInsets.all(sp(5)),
                        decoration: BoxDecoration(
                          color: p.brand,
                          borderRadius: BorderRadius.circular(24),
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
                                  TwSize.xl,
                                  TwWeight.bold,
                                  p.onBrand,
                                ).copyWith(fontSize: 22),
                              ),
                            ),
                            BrandText(
                              body,
                              style: tw(TwSize.sm, TwWeight.regular, p.onBrand),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  SizedBox(height: sp(3)),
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
                  SizedBox(height: sp(4)),
                  _PolicyIndex(sections: policySections(l).skip(1).toList()),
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

/// The policy sections as rows in one card; a row opens its text in place.
class _PolicyIndex extends StatefulWidget {
  const _PolicyIndex({required this.sections});

  final List<(String, String)> sections;

  @override
  State<_PolicyIndex> createState() => _PolicyIndexState();
}

class _PolicyIndexState extends State<_PolicyIndex> {
  final _open = <int>{};

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (n, (title, body)) in widget.sections.indexed) ...[
            if (n > 0) Container(height: 1, color: p.border),
            Semantics(
              expanded: _open.contains(n),
              child: Pressed(
                opacity: 0.7,
                semanticLabel: title,
                onTap: () => setState(
                  () => _open.contains(n) ? _open.remove(n) : _open.add(n),
                ),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    sp(4),
                    sp(3.5),
                    sp(3),
                    sp(3.5),
                  ),
                  child: ExcludeSemantics(
                    child: Row(
                      spacing: sp(2),
                      children: [
                        Expanded(
                          child: BrandText(
                            title,
                            style: tw(
                              TwSize.base,
                              _open.contains(n)
                                  ? TwWeight.semibold
                                  : TwWeight.regular,
                              p.foreground,
                            ),
                          ),
                        ),
                        Icon(
                          _open.contains(n)
                              ? Ionicons.chevronDown
                              : Ionicons.chevronForward,
                          size: 18,
                          color: p.foregroundMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (_open.contains(n))
              Padding(
                padding: EdgeInsets.fromLTRB(sp(4), 0, sp(4), sp(4)),
                child: BrandText(
                  body,
                  style: tw(TwSize.sm, TwWeight.regular, p.foreground),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
