import 'package:material_ui/material_ui.dart';

/// MyMovo palette: the "myMovo brand identity" colour board (owner
/// decision 2026-12-25, UX Phase 1), mapped onto the roles legacy-rn's
/// theme.ts defined (`DARK`, `LIGHT`, `chartColors`, `mymovoStatusColor`).
/// The legacy NativeWind utilities (`bg-card`, `text-foreground-muted`,
/// ...) map to these fields. To go back to the legacy palette, restore
/// these two constants from git history; nothing else reads raw colours.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.backgroundElevated,
    required this.card,
    required this.border,
    required this.foreground,
    required this.foregroundMuted,
    required this.brand,
    required this.teal,
    required this.danger,
    required this.live,
    required this.amber,
    required this.slate,
    required this.onBrand,
    required this.chart,
  });

  final Color background;
  final Color backgroundElevated;
  final Color card;
  final Color border;
  final Color foreground;
  final Color foregroundMuted;
  final Color brand;
  final Color teal;
  final Color danger;
  final Color live;
  final Color amber;
  final Color slate;
  final Color onBrand;

  /// Categorical chart colours, ordered for maximum adjacent contrast.
  final List<Color> chart;

  static const dark = AppPalette(
    // Brand dark: background #0A1F1F, cards #14302F.
    background: Color(0xFF0A1F1F),
    backgroundElevated: Color(0xFF14302F),
    card: Color(0xFF14302F),
    border: Color(0xFF24403F),
    // Brand text #FFFFFF; muted is the same teal-grey family.
    foreground: Color(0xFFFFFFFF),
    foregroundMuted: Color(0xFF9DB8B5),
    // Accent teal #5CC4BE; a deeper step of it for secondary teal.
    brand: Color(0xFF5CC4BE),
    teal: Color(0xFF3FA9A3),
    // Signal #FF7D5C.
    danger: Color(0xFFFF7D5C),
    // The brand has no green; status "live" keeps the legacy green.
    live: Color(0xFF4EDEA3),
    amber: Color(0xFFF7BC62),
    slate: Color(0xFF7F9A98),
    onBrand: Color(0xFF0A1F1F),
    chart: [
      Color(0xFFF7BC62), // amber
      Color(0xFF5CC4BE), // accent teal
      Color(0xFFFF7D5C), // signal
      Color(0xFFA78BFA), // violet (not a brand colour; keeps 4+ series apart)
      Color(0xFFB9E6E2), // pale teal
      Color(0xFF6AA8FF), // sky (teal-adjacent greens read as the accent)
      Color(0xFF7F9A98), // slate
    ],
  );

  static const light = AppPalette(
    // Brand mist surface #E7F0EF under white #FFFFFF cards.
    background: Color(0xFFE7F0EF),
    backgroundElevated: Color(0xFFD9E7E5),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFC9DCDA),
    // Ink #102524.
    foreground: Color(0xFF102524),
    foregroundMuted: Color(0xFF4A6361),
    // Primary teal #127774 and the deeper teal #0B5F5C.
    brand: Color(0xFF127774),
    teal: Color(0xFF0B5F5C),
    // Signal #F0532D.
    danger: Color(0xFFF0532D),
    live: Color(0xFF1FA35C),
    amber: Color(0xFFF2A93B),
    slate: Color(0xFF5E7472),
    onBrand: Color(0xFFFFFFFF),
    chart: [
      Color(0xFFF2A93B), // amber
      Color(0xFF127774), // primary teal
      Color(0xFFF0532D), // signal
      Color(0xFF0B3F3E), // darkest teal
      Color(0xFF8B5CF6), // violet (not a brand colour; keeps 4+ series apart)
      Color(0xFF5CC4BE), // light teal
      Color(0xFF5E7472), // slate
    ],
  );

  /// What the legacy Tailwind class `amber` (`text-amber`, `bg-amber`,
  /// `border-amber`) renders. tailwind.config.js maps that class to
  /// `--color-brand`, so it is the brand colour, not [amber]. Use this when
  /// porting a `className="...amber..."`; use [amber] for `palette.amber` in
  /// legacy JS styles.
  Color get amberClass => brand;

  /// The one status-colour mapping for the whole app (legacy
  /// `mymovoStatusColor`). Don't introduce status colours elsewhere.
  Color status(VehicleStatus s) => switch (s) {
    VehicleStatus.moving || VehicleStatus.online => live,
    VehicleStatus.idle || VehicleStatus.warning => amber,
    VehicleStatus.offline || VehicleStatus.muted => slate,
    VehicleStatus.breach || VehicleStatus.error => danger,
  };

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

enum VehicleStatus {
  moving,
  online,
  idle,
  warning,
  offline,
  muted,
  breach,
  error,
}

/// Legacy `ThemePreference`: stored in app settings as 'auto' | 'light' | 'dark'.
enum ThemePreference {
  auto,
  light,
  dark;

  ThemeMode get mode => switch (this) {
    ThemePreference.auto => ThemeMode.system,
    ThemePreference.light => ThemeMode.light,
    ThemePreference.dark => ThemeMode.dark,
  };

  static ThemePreference parse(String? value) =>
      ThemePreference.values.asNameMap()[value] ?? ThemePreference.auto;
}

/// Latin text (legacy FiraSans). Arabic glyphs fall back to [arabicFont].
const sansFont = 'FiraSans';
const monoFont = 'FiraCode';
const arabicFont = 'IBMPlexSansArabic';

/// Minimum touch target.
const minTouch = 48.0;

extension AppThemeContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}

extension Figures on TextStyle {
  /// Legacy `font-mono` figures: FiraCode with tabular digits.
  TextStyle get mono => copyWith(
    fontFamily: monoFont,
    fontFamilyFallback: const [arabicFont],
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Brand large figures: [mono] with the brand's tight tracking
  /// (-0.03em). For hero numbers; units go after them in a smaller size.
  TextStyle get figure {
    final size = fontSize ?? 14;
    return mono.copyWith(letterSpacing: -0.03 * size);
  }
}

ThemeData buildTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: p.brand,
    onPrimary: p.onBrand,
    secondary: p.teal,
    onSecondary: p.onBrand,
    tertiary: p.amber,
    onTertiary: p.onBrand,
    error: p.danger,
    onError: p.onBrand,
    surface: p.card,
    onSurface: p.foreground,
    onSurfaceVariant: p.foregroundMuted,
    surfaceContainerLowest: p.card,
    surfaceContainerLow: p.background,
    surfaceContainer: p.background,
    surfaceContainerHigh: p.backgroundElevated,
    surfaceContainerHighest: p.backgroundElevated,
    outline: p.border,
    outlineVariant: p.border,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.background,
    fontFamily: sansFont,
    fontFamilyFallback: const [arabicFont],
    dividerColor: p.border,
    extensions: [p],
    cardTheme: CardThemeData(
      color: p.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.border),
      ),
    ),
  );
}
