import 'package:material_ui/material_ui.dart';

/// MyMovo palette, ported 1:1 from legacy-rn/src/lib/theme.ts (`DARK`,
/// `LIGHT`, `chartColors`, `mymovoStatusColor`). The legacy NativeWind
/// utilities (`bg-card`, `text-foreground-muted`, ...) map to these fields.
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
    background: Color(0xFF10141A),
    backgroundElevated: Color(0xFF1C2026),
    card: Color(0xFF1C2026),
    border: Color(0xFF31353C),
    foreground: Color(0xFFDFE2EB),
    foregroundMuted: Color(0xFF849396),
    brand: Color(0xFF00E5FF),
    teal: Color(0xFF00DAF3),
    danger: Color(0xFFFFB4AB),
    live: Color(0xFF4EDEA3),
    amber: Color(0xFFFFC681),
    slate: Color(0xFF849396),
    onBrand: Color(0xFF10141A),
    chart: [
      Color(0xFFFFC681),
      Color(0xFF00DAF3),
      Color(0xFFFFB4AB),
      Color(0xFF00E5FF),
      Color(0xFFA78BFA),
      Color(0xFF4EDEA3),
      Color(0xFF849396),
    ],
  );

  static const light = AppPalette(
    background: Color(0xFFF3F6F7),
    backgroundElevated: Color(0xFFE5ECEE),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFD3DFE2),
    foreground: Color(0xFF182126),
    foregroundMuted: Color(0xFF475569),
    brand: Color(0xFF006875),
    teal: Color(0xFF0FA397),
    danger: Color(0xFFE5484D),
    live: Color(0xFF1FA35C),
    amber: Color(0xFFEA580C),
    slate: Color(0xFF64748B),
    onBrand: Color(0xFFFFFFFF),
    chart: [
      Color(0xFFEA580C),
      Color(0xFF0FA397),
      Color(0xFFFFB4AB),
      Color(0xFF006875),
      Color(0xFF8B5CF6),
      Color(0xFF4EDEA3),
      Color(0xFF64748B),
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
