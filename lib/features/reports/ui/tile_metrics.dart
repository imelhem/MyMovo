// Port of legacy-rn/src/components/reports/tile-metrics.ts: the shared KPI
// text for the carousel tiles and the summary grid. Formatting only.
import '../../../app/format.dart';
import '../../../domain/reports/types.dart';

/// Hard floor for any KPI tile; below it titles break between characters.
const minCard = 180.0;
const maxCard = 240.0;
const cardGap = 12.0;
const screenPadding = 32.0;

/// `unit` null is legacy's `'volume'` group.
String unitSuffix(OdometerUnit? unit) => switch (unit) {
  OdometerUnit.hours => 'hrs',
  null => 'L',
  final u => u.name,
};

/// Full-precision text, revealed on tap.
String fullValue(AppFormat f, MetricKind kind, double value, [String? unit]) {
  if (!value.isFinite) return '—';
  return switch (kind) {
    MetricKind.money => f.money(value),
    MetricKind.distance => f.km(value, unit == 'mi' ? 'mi' : 'km'),
    MetricKind.electricConsumption =>
      '${f.compact(value)} kWh/100 ${unit == 'mi' ? 'mi' : 'km'}',
    MetricKind.efficiency => f.efficiency(value),
    MetricKind.pricePerVolume => '${f.money(value)}/${unit ?? 'L'}',
    MetricKind.pricePerDistance => '${f.money(value)}/${unit ?? 'km'}',
    _ => f.compact(value),
  };
}

/// Tile-sized text: compact so it cannot overflow a narrow card.
String compactValue(
  AppFormat f,
  MetricKind kind,
  double value, [
  String? unit,
]) {
  if (!value.isFinite) return '—';
  return switch (kind) {
    MetricKind.money => f.moneyCompact(value),
    MetricKind.distance =>
      unit == 'hours'
          ? '${f.compact(value)} hrs'
          : '${f.compact(value)} ${unit ?? 'km'}',
    MetricKind.electricConsumption =>
      '${f.compact(value)} kWh/100 ${unit == 'mi' ? 'mi' : 'km'}',
    MetricKind.efficiency => f.efficiency(value),
    MetricKind.pricePerVolume => '${f.moneyCompact(value)}/${unit ?? 'L'}',
    MetricKind.pricePerDistance => '${f.moneyCompact(value)}/${unit ?? 'km'}',
    _ => f.compact(value),
  };
}

/// Legacy `widget.byUnit?.[0]?.unit` as its string ('volume' for null).
String? widgetUnit(ReportWidget? w) => switch (w?.byUnit) {
  final b? when b.isNotEmpty => b.first.unit?.name ?? 'volume',
  _ => null,
};
