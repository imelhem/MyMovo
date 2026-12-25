// Ports legacy-rn/src/ads/dashboard-banner.android.tsx (InlineAdBanner)
// and legacy-rn/src/ads/privacy-options.tsx (AdPrivacyOptions).
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/session.dart';
import '../../../app/theme.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../shared/widgets/tw.dart';
import '../purchases/provider.dart';
import 'ads.dart';
import 'config.dart';

/// Draws one banner. Tests replace it: the real one is a platform view.
typedef AdViewBuilder = Widget Function({
  required String unitId,
  required int width,
  required int maxHeight,
  required VoidCallback onFailed,
});

final adViewBuilderProvider = Provider<AdViewBuilder>(
  (ref) =>
      ({
        required unitId,
        required width,
        required maxHeight,
        required onFailed,
      }) => _BannerView(
        key: ValueKey('$unitId:$width'),
        unitId: unitId,
        width: width,
        maxHeight: maxHeight,
        onFailed: onFailed,
      ),
);

/// Legacy `InlineAdBanner`: only for a free, unlocked, focused screen once
/// consent allows ads; hidden for good after a failed load. Requests carry
/// no vehicle data and are non-personalised.
class InlineAdBanner extends ConsumerStatefulWidget {
  const InlineAdBanner({super.key, this.unitId = dashboardBannerId});
  final String unitId;

  @override
  ConsumerState<InlineAdBanner> createState() => _InlineAdBannerState();
}

class _InlineAdBannerState extends ConsumerState<InlineAdBanner> {
  var _failed = false;
  var _wasFocused = false;

  /// Legacy `useFocusEffect`: the screen is on top and its tab is visible.
  bool _focused(BuildContext context) =>
      TickerMode.valuesOf(context).enabled &&
      (ModalRoute.of(context)?.isCurrent ?? true);

  @override
  Widget build(BuildContext context) {
    final ads = ref.watch(adsProvider);
    final purchases = ref.watch(purchasesProvider);
    final locked = ref.watch(sessionProvider).locked;
    final focused = _focused(context);
    final eligible = !locked && purchases.ready && !purchases.hasPro;
    if (focused && !_wasFocused && eligible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(adsProvider.notifier).start();
      });
    }
    _wasFocused = focused && eligible;
    if (!eligible || !ads.ready || !focused || _failed) {
      return const SizedBox.shrink();
    }
    final p = context.palette;
    final build = ref.watch(adViewBuilderProvider);
    return Padding(
      // my-6 items-center gap-2
      padding: EdgeInsets.symmetric(vertical: sp(6)),
      child: ClipRect(
        child: Column(
          spacing: sp(2),
          children: [
            Text(
              AppLocalizations.of(context).settingsAdsAdvertisement,
              style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
            ),
            LayoutBuilder(
              builder: (context, _) {
                final width = MediaQuery.sizeOf(context).width;
                return build(
                  unitId: kDebugMode ? testBannerId : widget.unitId,
                  width: (width - 32).floor().clamp(1, 100000),
                  maxHeight: 100,
                  onFailed: () {
                    if (mounted) setState(() => _failed = true);
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerView extends StatefulWidget {
  const _BannerView({
    super.key,
    required this.unitId,
    required this.width,
    required this.maxHeight,
    required this.onFailed,
  });
  final String unitId;
  final int width;
  final int maxHeight;
  final VoidCallback onFailed;

  @override
  State<_BannerView> createState() => _BannerViewState();
}

class _BannerViewState extends State<_BannerView> {
  BannerAd? _ad;
  AdSize? _size;

  @override
  void initState() {
    super.initState();
    _ad = BannerAd(
      adUnitId: widget.unitId,
      size: AdSize.getInlineAdaptiveBannerAdSize(
        widget.width,
        widget.maxHeight,
      ),
      request: const AdRequest(nonPersonalizedAds: true),
      listener: BannerAdListener(
        onAdLoaded: (ad) async {
          final size = await (ad as BannerAd).getPlatformAdSize();
          if (mounted) setState(() => _size = size);
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          _ad = null;
          widget.onFailed();
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    final size = _size;
    if (ad == null || size == null) return const SizedBox.shrink();
    return SizedBox(
      width: size.width.toDouble(),
      height: size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }
}

/// Legacy `AdPrivacyOptions`: a card that reopens the consent choices,
/// shown only where the UMP SDK says the user must be able to.
class AdPrivacyOptions extends ConsumerStatefulWidget {
  const AdPrivacyOptions({super.key});

  @override
  ConsumerState<AdPrivacyOptions> createState() => _AdPrivacyOptionsState();
}

class _AdPrivacyOptionsState extends ConsumerState<AdPrivacyOptions> {
  var _busy = false;

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(adsProvider).privacyOptionsRequired) {
      return const SizedBox.shrink();
    }
    final p = context.palette;
    return Semantics(
      enabled: !_busy,
      child: Pressed(
        opacity: 0.7,
        semanticLabel: AppLocalizations.of(context).settingsAdsPrivacyOptions,
        onTap: _busy
            ? null
            : () async {
                setState(() => _busy = true);
                try {
                  await ref.read(adsProvider.notifier).showPrivacyOptions();
                } finally {
                  if (mounted) setState(() => _busy = false);
                }
              },
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(sp(4)),
          decoration: BoxDecoration(
            color: p.card,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(radius2xl),
          ),
          child: Text(
            AppLocalizations.of(context).settingsAdsPrivacyOptions,
            style: tw(TwSize.base, TwWeight.medium, p.brand),
          ),
        ),
      ),
    );
  }
}
