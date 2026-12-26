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
    required this.amberFill,
    required this.onAmberFill,
    required this.hero,
    required this.heroChip,
    required this.heroFigure,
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

  /// A tile filled with the expense colour, and the text on it. [amber] is
  /// for text and lines; this is for fills (the brand never sets amber as
  /// text on white).
  final Color amberFill;
  final Color onAmberFill;

  /// The Garage odometer card: its fill, the vehicle chip on it, and the
  /// big figure. Text on it is white.
  final Color hero;
  final Color heroChip;
  final Color heroFigure;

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
    amberFill: Color(0xFFFFC681),
    onAmberFill: Color(0xFF10141A),
    hero: Color(0xFF00363D),
    heroChip: Color(0xFF004F59),
    heroFigure: Color(0xFF00E5FF),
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
    amberFill: Color(0xFFFFC681),
    onAmberFill: Color(0xFF182126),
    hero: Color(0xFF006875),
    heroChip: Color(0xFF00525C),
    heroFigure: Color(0xFFFFFFFF),
  );

  /// The myMovo brand palette (brand identity, Colour board): teal, mist,
  /// ink, amber and signal. Amber and signal are fills here; where the app
  /// sets them as text ([amber], [danger]) they are darkened to read at
  /// 4.5:1 on white.
  static const brandLight = AppPalette(
    background: Color(0xFFE7F0EF),
    backgroundElevated: Color(0xFFD9E7E5),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFC9DCDA),
    foreground: Color(0xFF102524),
    foregroundMuted: Color(0xFF4A6361),
    brand: Color(0xFF127774),
    teal: Color(0xFF0B5F5C),
    danger: Color(0xFFC0391A),
    live: Color(0xFF127774),
    amber: Color(0xFF8F5600),
    slate: Color(0xFF4A6361),
    onBrand: Color(0xFFFFFFFF),
    chart: [
      Color(0xFF127774),
      Color(0xFFF2A93B),
      Color(0xFFF0532D),
      Color(0xFF0B3F3E),
      Color(0xFF5CC4BE),
      Color(0xFFC9DCDA),
      Color(0xFF4A6361),
    ],
    amberFill: Color(0xFFF2A93B),
    onAmberFill: Color(0xFF102524),
    hero: Color(0xFF127774),
    heroChip: Color(0xFF0B5F5C),
    heroFigure: Color(0xFFFFFFFF),
  );

  /// Brand dark: Night, Card and the light accents.
  static const brandDark = AppPalette(
    background: Color(0xFF0A1F1F),
    backgroundElevated: Color(0xFF1B3B3A),
    card: Color(0xFF14302F),
    border: Color(0xFF24403F),
    foreground: Color(0xFFE7F0EF),
    foregroundMuted: Color(0xFF9DB8B5),
    brand: Color(0xFF5CC4BE),
    teal: Color(0xFF5CC4BE),
    danger: Color(0xFFFF7D5C),
    live: Color(0xFF5CC4BE),
    amber: Color(0xFFF7BC62),
    slate: Color(0xFF9DB8B5),
    onBrand: Color(0xFF0A1F1F),
    chart: [
      Color(0xFF5CC4BE),
      Color(0xFFF7BC62),
      Color(0xFFFF7D5C),
      Color(0xFFE7F0EF),
      Color(0xFF127774),
      Color(0xFF9DB8B5),
      Color(0xFF24403F),
    ],
    amberFill: Color(0xFFF7BC62),
    onAmberFill: Color(0xFF102524),
    hero: Color(0xFF14302F),
    heroChip: Color(0xFF0B3F3E),
    heroFigure: Color(0xFF5CC4BE),
  );

  // The other four options on the brand identity's "Colour options" page
  // (brand, accent, text and background from each key board). Their dark
  // variants and text shades are derived from those four colours, each
  // checked to read at 4.5:1 (test/features/settings/color_theme_test.dart).
  static const roadBlueLight = AppPalette(
    background: Color(0xFFE9EFF7),
    backgroundElevated: Color(0xFFD9E4F1),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFCAD9EC),
    foreground: Color(0xFF0F1C30),
    foregroundMuted: Color(0xFF5B6676),
    brand: Color(0xFF0B4FA8),
    teal: Color(0xFF093F86),
    danger: Color(0xFFC0391A),
    live: Color(0xFF1F7A4D),
    amber: Color(0xFF8F5600),
    slate: Color(0xFF5B6676),
    onBrand: Color(0xFFFFFFFF),
    chart: [
      Color(0xFF0B4FA8),
      Color(0xFFFFCB2E),
      Color(0xFFF0532D),
      Color(0xFF072F65),
      Color(0xFF799ECF),
      Color(0xFFBDCFE7),
      Color(0xFF5B6676),
    ],
    amberFill: Color(0xFFFFCB2E),
    onAmberFill: Color(0xFF0F1C30),
    hero: Color(0xFF0B4FA8),
    heroChip: Color(0xFF093E83),
    heroFigure: Color(0xFFFFFFFF),
  );

  static const roadBlueDark = AppPalette(
    background: Color(0xFF020D1B),
    backgroundElevated: Color(0xFF041C3C),
    card: Color(0xFF03152C),
    border: Color(0xFF052147),
    foreground: Color(0xFFE9EFF7),
    foregroundMuted: Color(0xFF8D98A6),
    brand: Color(0xFF608DC6),
    teal: Color(0xFF608DC6),
    danger: Color(0xFFFF7D5C),
    live: Color(0xFF5CC4BE),
    amber: Color(0xFFFFCB2E),
    slate: Color(0xFF8D98A6),
    onBrand: Color(0xFF020D1B),
    chart: [
      Color(0xFF608DC6),
      Color(0xFFFFCB2E),
      Color(0xFFFF7D5C),
      Color(0xFFE9EFF7),
      Color(0xFF3C72B9),
      Color(0xFF8D98A6),
      Color(0xFF052147),
    ],
    amberFill: Color(0xFFFFCB2E),
    onAmberFill: Color(0xFF0F1C30),
    hero: Color(0xFF03152C),
    heroChip: Color(0xFF042043),
    heroFigure: Color(0xFF608DC6),
  );

  static const asphaltLight = AppPalette(
    background: Color(0xFFEFF0EE),
    backgroundElevated: Color(0xFFE2E3E1),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFD4D6D5),
    foreground: Color(0xFF1A1E21),
    foregroundMuted: Color(0xFF656869),
    brand: Color(0xFF2F363B),
    teal: Color(0xFF262B2F),
    danger: Color(0xFFC0391A),
    live: Color(0xFF1F7A4D),
    amber: Color(0xFF8F5600),
    slate: Color(0xFF656869),
    onBrand: Color(0xFFFFFFFF),
    chart: [
      Color(0xFF2F363B),
      Color(0xFFFFC91F),
      Color(0xFFF0532D),
      Color(0xFF1C2023),
      Color(0xFF8D9093),
      Color(0xFFC9CBCA),
      Color(0xFF656869),
    ],
    amberFill: Color(0xFFFFC91F),
    onAmberFill: Color(0xFF1A1E21),
    hero: Color(0xFF2F363B),
    heroChip: Color(0xFF252A2E),
    heroFigure: Color(0xFFFFFFFF),
  );

  static const asphaltDark = AppPalette(
    background: Color(0xFF080909),
    backgroundElevated: Color(0xFF111315),
    card: Color(0xFF0C0E0F),
    border: Color(0xFF141719),
    foreground: Color(0xFFEFF0EE),
    foregroundMuted: Color(0xFF949695),
    brand: Color(0xFF808488),
    teal: Color(0xFF808488),
    danger: Color(0xFFFF7D5C),
    live: Color(0xFF5CC4BE),
    amber: Color(0xFFFFC91F),
    slate: Color(0xFF949695),
    onBrand: Color(0xFF080909),
    chart: [
      Color(0xFF808488),
      Color(0xFFFFC91F),
      Color(0xFFFF7D5C),
      Color(0xFFEFF0EE),
      Color(0xFF595E62),
      Color(0xFF949695),
      Color(0xFF141719),
    ],
    amberFill: Color(0xFFFFC91F),
    onAmberFill: Color(0xFF1A1E21),
    hero: Color(0xFF0C0E0F),
    heroChip: Color(0xFF131618),
    heroFigure: Color(0xFF808488),
  );

  static const racingLight = AppPalette(
    background: Color(0xFFEDF2EC),
    backgroundElevated: Color(0xFFDDE7DF),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFCEDCD3),
    foreground: Color(0xFF13221A),
    foregroundMuted: Color(0xFF5F6B64),
    brand: Color(0xFF0F5238),
    teal: Color(0xFF0C422D),
    danger: Color(0xFFC0391A),
    live: Color(0xFF1F7A4D),
    amber: Color(0xFF8F5600),
    slate: Color(0xFF5F6B64),
    onBrand: Color(0xFFFFFFFF),
    chart: [
      Color(0xFF0F5238),
      Color(0xFFF3B83F),
      Color(0xFFF0532D),
      Color(0xFF093122),
      Color(0xFF7BA092),
      Color(0xFFC1D2C8),
      Color(0xFF5F6B64),
    ],
    amberFill: Color(0xFFF3B83F),
    onAmberFill: Color(0xFF13221A),
    hero: Color(0xFF0F5238),
    heroChip: Color(0xFF0C402C),
    heroFigure: Color(0xFFFFFFFF),
  );

  static const racingDark = AppPalette(
    background: Color(0xFF020D09),
    backgroundElevated: Color(0xFF051E14),
    card: Color(0xFF04150F),
    border: Color(0xFF062218),
    foreground: Color(0xFFEDF2EC),
    foregroundMuted: Color(0xFF909A94),
    brand: Color(0xFF638F7E),
    teal: Color(0xFF638F7E),
    danger: Color(0xFFFF7D5C),
    live: Color(0xFF5CC4BE),
    amber: Color(0xFFF3B83F),
    slate: Color(0xFF909A94),
    onBrand: Color(0xFF020D09),
    chart: [
      Color(0xFF638F7E),
      Color(0xFFF3B83F),
      Color(0xFFFF7D5C),
      Color(0xFFEDF2EC),
      Color(0xFF3F7560),
      Color(0xFF909A94),
      Color(0xFF062218),
    ],
    amberFill: Color(0xFFF3B83F),
    onAmberFill: Color(0xFF13221A),
    hero: Color(0xFF04150F),
    heroChip: Color(0xFF062116),
    heroFigure: Color(0xFF638F7E),
  );

  static const plumLight = AppPalette(
    background: Color(0xFFF3EEF5),
    backgroundElevated: Color(0xFFE8E0EC),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFDED3E2),
    foreground: Color(0xFF24152C),
    foregroundMuted: Color(0xFF6C6172),
    brand: Color(0xFF5A2A6E),
    teal: Color(0xFF482258),
    danger: Color(0xFFC0391A),
    live: Color(0xFF1F7A4D),
    amber: Color(0xFF8F5600),
    slate: Color(0xFF6C6172),
    onBrand: Color(0xFFFFFFFF),
    chart: [
      Color(0xFF5A2A6E),
      Color(0xFFFFB27A),
      Color(0xFFF0532D),
      Color(0xFF361942),
      Color(0xFFA48AAF),
      Color(0xFFD4C7DA),
      Color(0xFF6C6172),
    ],
    amberFill: Color(0xFFFFB27A),
    onAmberFill: Color(0xFF24152C),
    hero: Color(0xFF5A2A6E),
    heroChip: Color(0xFF462156),
    heroFigure: Color(0xFFFFFFFF),
  );

  static const plumDark = AppPalette(
    background: Color(0xFF0E0712),
    backgroundElevated: Color(0xFF200F28),
    card: Color(0xFF170B1D),
    border: Color(0xFF26122E),
    foreground: Color(0xFFF3EEF5),
    foregroundMuted: Color(0xFF9B939F),
    brand: Color(0xFF9678A3),
    teal: Color(0xFF9678A3),
    danger: Color(0xFFFF7D5C),
    live: Color(0xFF5CC4BE),
    amber: Color(0xFFFFB27A),
    slate: Color(0xFF9B939F),
    onBrand: Color(0xFF0E0712),
    chart: [
      Color(0xFF9678A3),
      Color(0xFFFFB27A),
      Color(0xFFFF7D5C),
      Color(0xFFF3EEF5),
      Color(0xFF7B558B),
      Color(0xFF9B939F),
      Color(0xFF26122E),
    ],
    amberFill: Color(0xFFFFB27A),
    onAmberFill: Color(0xFF24152C),
    hero: Color(0xFF170B1D),
    heroChip: Color(0xFF24112C),
    heroFigure: Color(0xFF9678A3),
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

/// The colour theme (Pro): [classic] is the shipped app's palette; the
/// rest are the brand identity's "Colour options", [teal] first. Stored in
/// preferences, not in the legacy settings table, so legacy builds and
/// backups never see it.
enum AppColorTheme {
  classic(AppPalette.light, AppPalette.dark),
  teal(AppPalette.brandLight, AppPalette.brandDark),
  roadBlue(AppPalette.roadBlueLight, AppPalette.roadBlueDark),
  asphalt(AppPalette.asphaltLight, AppPalette.asphaltDark),
  racing(AppPalette.racingLight, AppPalette.racingDark),
  plum(AppPalette.plumLight, AppPalette.plumDark);

  const AppColorTheme(this.light, this.dark);
  final AppPalette light;
  final AppPalette dark;

  AppPalette palette(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  static AppColorTheme parse(String? value) =>
      AppColorTheme.values.asNameMap()[value] ?? AppColorTheme.classic;

  /// The app icon in this theme: the tile and the "M" take the theme's
  /// brand colour, the plate a darker shade; the signal "o" stays.
  Color get iconTile => light.hero;
  Color get iconPlate => this == AppColorTheme.teal
      ? const Color(0xFF0B3F3E)
      : Color.lerp(light.hero, const Color(0xFF000000), 0.45)!;

  /// The Android launcher alias for this theme (AndroidManifest.xml
  /// `activity-alias`), and the stem of its icon resources. The names ship
  /// in the manifest: keep them.
  String get androidAlias =>
      '.Icon${name[0].toUpperCase()}${name.substring(1)}';
  String get androidIconStem =>
      name.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');

  /// The iOS alternate icon for this theme; Teal is the main icon (null).
  String? get iosIconName => this == AppColorTheme.teal
      ? null
      : 'AppIcon-${name[0].toUpperCase()}${name.substring(1)}';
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

ThemeData buildTheme(
  Brightness brightness, [
  AppColorTheme colors = AppColorTheme.classic,
]) {
  final p = colors.palette(brightness);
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
