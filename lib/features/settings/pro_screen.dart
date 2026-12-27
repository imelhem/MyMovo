// Port of legacy-rn/src/app/pro.tsx: the myMovo Pro paywall, restore and the
// store links.
import 'color_theme_picker.dart';

import 'dart:async';

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/ionicons.dart';
import '../../app/theme.dart';
import '../../core/platform/purchases/context.dart';
import '../../core/platform/purchases/provider.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/brand_art.dart';
import '../../shared/widgets/brand_text.dart';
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
  StorePackage? _selected;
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

  String _billed(AppLocalizations l, StorePackageType type) => switch (type) {
    StorePackageType.weekly => l.settingsProBilledWeekly,
    StorePackageType.monthly => l.settingsProBilledMonthly,
    _ => l.settingsProBilledYearly,
  };

  /// The plan Subscribe buys: the one tapped, else annual, else the first.
  StorePackage? _chosen(List<StorePackage> offered) =>
      offered.where((pk) => identical(pk, _selected)).firstOrNull ??
      offered.where((pk) => pk.type == StorePackageType.annual).firstOrNull ??
      offered.firstOrNull;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final purchases = ref.watch(purchasesProvider);
    final store = ref.read(purchasesProvider.notifier);
    final open = ref.read(openUrlProvider);
    final enabled = !_busy && purchases.ready;
    // App UI design: annual, monthly, weekly.
    final offered = [
      for (final pack in purchases.packages)
        if (pack.type != StorePackageType.other) pack,
    ]..sort((a, b) => _order(a.type).compareTo(_order(b.type)));
    final chosen = _chosen(offered);
    final plan = Color.lerp(p.brand, const Color(0xFF000000), 0.2)!;
    final onFill = p.onBrand;
    TextStyle text(double size, FontWeight w, {bool mono = false}) => tw(
      TwSize.base,
      TwWeight.regular,
      onFill,
      mono: mono,
    ).copyWith(fontSize: size, fontWeight: w);
    final selling = !purchases.hasPro && purchases.supported;

    Widget link(String label, VoidCallback? onTap) => Pressed(
      onTap: onTap,
      semanticLabel: label,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: sp(2), horizontal: sp(2)),
        child: BrandText(
          label,
          textAlign: TextAlign.center,
          style: text(16, FontWeight.w500).copyWith(
            decoration: TextDecoration.underline,
            decorationColor: onFill,
          ),
        ),
      ),
    );

    final children = <Widget>[
      // The board's wordmark: "myMov" and the signal "o".
      Semantics(
        header: true,
        label: 'myMovo Pro',
        excludeSemantics: true,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            spacing: 4,
            children: [
              Text(
                'myMov',
                style: text(52, FontWeight.w700).copyWith(height: 1),
              ),
              CustomPaint(
                size: const Size(33, 46),
                painter: _SignalO(ring: p.brand),
              ),
            ],
          ),
        ),
      ),
      BrandText(
        purchases.hasPro ? l.settingsProActive : l.settingsProHeadline,
        style: text(34, FontWeight.w700).copyWith(height: 1.15),
      ),
      for (final feature in l.settingsProFeatures.split(' · '))
        Row(
          spacing: sp(4),
          children: [
            Icon(Ionicons.checkmark, size: 24, color: p.amberFill),
            Expanded(
              child: BrandText(feature, style: text(18, FontWeight.w400)),
            ),
          ],
        ),
      const _ProCarsArt(),
      // With Pro there are no plans: the themes follow the status.
      if (purchases.hasPro || !purchases.supported) const ColorThemePicker(),
      if (!purchases.ready || _busy)
        Semantics(
          label: l.settingsProLoading,
          child: Center(child: CircularProgressIndicator(color: onFill)),
        ),
      if (selling)
        for (final pack in offered)
          Opacity(
            opacity: enabled ? 1 : 0.5,
            child: Pressed(
              onTap: enabled ? () => setState(() => _selected = pack) : null,
              semanticLabel:
                  '${_period(l, pack.type)}, ${pack.priceString}, '
                  '${_billed(l, pack.type)}',
              child: Semantics(
                selected: identical(pack, chosen),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: sp(5),
                    vertical: sp(4),
                  ),
                  decoration: BoxDecoration(
                    color: plan,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: identical(pack, chosen) ? p.amberFill : plan,
                      width: 3,
                    ),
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
                              style: text(19, FontWeight.w700),
                            ),
                            BrandText(
                              _billed(l, pack.type),
                              style: text(15, FontWeight.w400),
                            ),
                          ],
                        ),
                      ),
                      BrandText(
                        pack.priceString,
                        style: text(17, FontWeight.w500, mono: true),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      if (selling && chosen != null)
        Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Pressed(
            onTap: enabled ? () => _run(() => store.purchase(chosen)) : null,
            semanticLabel: l.settingsProSubscribe,
            child: Container(
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.amberFill,
                borderRadius: BorderRadius.circular(22),
              ),
              child: BrandText(
                l.settingsProSubscribe,
                style: tw(
                  TwSize.lg,
                  TwWeight.bold,
                  p.onAmberFill,
                ).copyWith(fontSize: 18),
              ),
            ),
          ),
        ),
      if (!purchases.hasPro &&
          purchases.ready &&
          purchases.packages.isEmpty) ...[
        BrandText(l.settingsProUnavailable, style: text(16, FontWeight.w400)),
        link(l.settingsProRetry, _busy ? null : () => _run(store.refresh)),
      ],
      if (_notice.isNotEmpty)
        Semantics(
          liveRegion: true,
          child: BrandText(_notice, style: text(16, FontWeight.w500)),
        ),
      BrandText(
        l.settingsProFreeLimit,
        textAlign: TextAlign.center,
        style: text(16, FontWeight.w400),
      ),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: sp(4),
        children: [
          if (purchases.supported)
            link(
              l.settingsProRestore,
              enabled ? () => _run(store.restore, restoring: true) : null,
            ),
          link(l.settingsProManage, () => unawaited(open(proManageUrl))),
          link(l.settingsProPrivacy, () => unawaited(open(proPrivacyUrl))),
        ],
      ),
      BrandText(
        l.settingsProRenewal,
        textAlign: TextAlign.center,
        style: text(14, FontWeight.w400),
      ),
      // Without Pro the locked themes close the page.
      if (selling) const ColorThemePicker(),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: p.brand,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(sp(5), sp(3), sp(5), sp(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Pressed(
                    onTap: () => context.canPop()
                        ? context.pop()
                        : context.go('/settings'),
                    semanticLabel: l.commonClose,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: plan,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(Ionicons.close, size: 24, color: onFill),
                    ),
                  ),
                ),
                for (final (i, w) in children.indexed)
                  Padding(
                    padding: EdgeInsets.only(top: i == 0 ? sp(2) : sp(5)),
                    child: w,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static int _order(StorePackageType t) => switch (t) {
    StorePackageType.annual => 0,
    StorePackageType.monthly => 1,
    StorePackageType.weekly => 2,
    _ => 3,
  };
}

/// The paywall's row of vehicles, the middle one larger, running off both
/// edges as on the board.
class _ProCarsArt extends StatelessWidget {
  const _ProCarsArt();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: 84,
      // The scroll view clips at the screen edge, so the cars run to it.
      child: OverflowBox(
        maxWidth: double.infinity,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              CustomPaint(
                size: Size(150, 74),
                painter: ProCarPainter(
                  body: Color(0xFFF2A93B),
                  trim: Color(0xFFC98516),
                ),
              ),
              CustomPaint(
                size: Size(170, 84),
                painter: ProCarPainter(
                  body: Color(0xFFFFFFFF),
                  trim: Color(0xFFC9DCDA),
                  truck: true,
                ),
              ),
              CustomPaint(
                size: Size(150, 74),
                painter: ProCarPainter(
                  body: Color(0xFF5CC4BE),
                  trim: Color(0xFF3A9A94),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The wordmark's "o" on the brand fill (Pro board): a white drum, its
/// bands and the ring in [ring], in a 72×100 box.
class _SignalO extends CustomPainter {
  const _SignalO({required this.ring});

  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 72, size.height / 100);
    canvas.clipRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 72, 100),
        const Radius.circular(14),
      ),
    );
    canvas.drawPaint(Paint()..color = const Color(0xFFFFFFFF));
    final band = Paint()..color = const Color(0x8CCFDEDD);
    canvas
      ..drawRect(const Rect.fromLTWH(0, 0, 72, 9), band)
      ..drawRect(const Rect.fromLTWH(0, 91, 72, 9), band)
      ..drawOval(
        Rect.fromCenter(center: const Offset(36, 51), width: 43, height: 41),
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = 15,
      );
  }

  @override
  bool shouldRepaint(_SignalO old) => old.ring != ring;
}
