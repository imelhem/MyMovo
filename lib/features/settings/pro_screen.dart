// Port of legacy-rn/src/app/pro.tsx: the myMovo Pro paywall, restore and the
// store links.
import 'color_theme_picker.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/ionicons.dart';
import '../../app/theme.dart';
import '../../core/platform/purchases/context.dart';
import '../../core/platform/purchases/provider.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/brand_text.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/tw.dart';

const proPrivacyUrl = 'https://mymovo.mabi3ati.com/privacy.html';
const proManageUrl =
    'https://play.google.com/store/account/subscriptions?sku=mymovo_pro&package=mymovo.mypp';

/// Opens a store or policy link. Overridden in tests.
final openUrlProvider = Provider<Future<void> Function(String url)>(
  (ref) =>
      (url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
);

class ProScreen extends ConsumerStatefulWidget {
  const ProScreen({super.key});

  @override
  ConsumerState<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends ConsumerState<ProScreen> {
  bool _busy = false;
  String _notice = '';

  Future<void> _run(
    Future<Object?> Function() action, {
    bool restoring = false,
  }) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _notice = '';
    });
    try {
      final active = await action();
      if (restoring && mounted) {
        setState(
          () => _notice = active == true
              ? l.settingsProRestored
              : l.settingsProNothingToRestore,
        );
      }
    } catch (_) {
      if (mounted) setState(() => _notice = l.settingsProError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _period(AppLocalizations l, StorePackageType type) => switch (type) {
    StorePackageType.weekly => l.settingsProWeekly,
    StorePackageType.monthly => l.settingsProMonthly,
    _ => l.settingsProAnnual,
  };

  Widget _link(String label, VoidCallback? onTap, {bool border = false}) {
    final p = context.palette;
    return Pressed(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: sp(2.5)),
        decoration: border
            ? BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
              )
            : null,
        alignment: Alignment.center,
        child: BrandText(
          label,
          style: tw(TwSize.base, TwWeight.semibold, p.brand),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final purchases = ref.watch(purchasesProvider);
    final store = ref.read(purchasesProvider.notifier);
    final open = ref.read(openUrlProvider);
    final enabled = !_busy && purchases.ready;
    final offered = [
      for (final pack in purchases.packages)
        if (pack.type != StorePackageType.other) pack,
    ];

    final children = <Widget>[
      // App UI design: the offer on the brand fill, with a checklist.
      Container(
        padding: EdgeInsets.all(sp(5)),
        decoration: BoxDecoration(
          color: p.brand,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: sp(3),
          children: [
            BrandText(
              purchases.hasPro ? l.settingsProActive : l.settingsProUpgrade,
              style: tw(
                TwSize.x2l,
                TwWeight.bold,
                p.onBrand,
              ).copyWith(fontSize: 28),
            ),
            for (final feature in l.settingsProFeatures.split(' · '))
              Row(
                spacing: sp(3),
                children: [
                  Icon(Ionicons.checkmark, size: 20, color: p.amberFill),
                  Expanded(
                    child: BrandText(
                      feature,
                      style: tw(
                        TwSize.base,
                        TwWeight.regular,
                        p.onBrand,
                      ).copyWith(fontSize: 17),
                    ),
                  ),
                ],
              ),
            BrandText(
              l.settingsProFreeLimit,
              style: tw(TwSize.sm, TwWeight.regular, p.onBrand),
            ),
          ],
        ),
      ),
      if (!purchases.ready || _busy)
        Semantics(
          label: l.settingsProLoading,
          child: const Center(child: CircularProgressIndicator()),
        ),
      if (!purchases.hasPro && purchases.supported)
        for (final pack in offered)
          Opacity(
            opacity: enabled ? 1 : 0.5,
            child: Pressed(
              onTap: enabled ? () => _run(() => store.purchase(pack)) : null,
              semanticLabel: _period(l, pack.type),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: sp(5),
                  vertical: sp(4),
                ),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  spacing: sp(3),
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          BrandText(
                            _period(l, pack.type),
                            style: tw(TwSize.lg, TwWeight.bold, p.foreground),
                          ),
                          BrandText(
                            l.settingsProSubscribe,
                            style: tw(TwSize.sm, TwWeight.semibold, p.brand),
                          ),
                        ],
                      ),
                    ),
                    BrandText(
                      '${pack.priceString} / ${_period(l, pack.type)}',
                      style: tw(
                        TwSize.base,
                        TwWeight.regular,
                        p.foreground,
                        mono: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      if (!purchases.hasPro &&
          purchases.ready &&
          purchases.packages.isEmpty) ...[
        BrandText(
          l.settingsProUnavailable,
          style: tw(TwSize.base, TwWeight.regular, p.foregroundMuted),
        ),
        _link(l.settingsProRetry, _busy ? null : () => _run(store.refresh)),
      ],
      if (_notice.isNotEmpty)
        Semantics(
          liveRegion: true,
          child: BrandText(
            _notice,
            style: tw(TwSize.base, TwWeight.regular, p.foreground),
          ),
        ),
      // With Pro the themes come right after the status; without, the plans
      // do and the themes close the list.
      if (purchases.hasPro || !purchases.supported) const ColorThemePicker(),
      BrandText(
        l.settingsProRenewal,
        style: tw(TwSize.sm, TwWeight.regular, p.foregroundMuted),
      ),
      if (purchases.supported)
        _link(
          l.settingsProRestore,
          enabled ? () => _run(store.restore, restoring: true) : null,
          border: true,
        ),
      _link(l.settingsProManage, () => unawaited(open(proManageUrl))),
      _link(l.settingsProPrivacy, () => unawaited(open(proPrivacyUrl))),
      if (!purchases.hasPro && purchases.supported) const ColorThemePicker(),
    ];

    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sp(4)),
              child: const ScreenHeader(
                title: 'myMovo Pro',
                backTo: '/settings',
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(12)),
                itemCount: children.length,
                separatorBuilder: (_, _) => SizedBox(height: sp(5)),
                itemBuilder: (_, i) => children[i],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
