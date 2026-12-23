import type { ChartSpec, ReportResult } from './types';
import { fullValue } from '@/components/reports/tile-metrics';
import { formatFillAmount, fillUnitSuffix, formatKm } from '@/utils/format';
import { getActiveLocaleTag } from '@/i18n/formatting';

export type ReportPdfInput = {
  title: string;
  vehicle: string;
  period: string;
  entries: string;
  result: ReportResult;
  tab: string;
  unit?: string;
  rtl: boolean;
  translate: (key: string) => string;
  empty: string;
};
const escape = (value: unknown) =>
  String(value).replace(
    /[&<>"']/g,
    (char) =>
      ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[
        char
      ]!,
  );
const number = (value: number) =>
  Number.isFinite(value)
    ? value.toLocaleString(getActiveLocaleTag(), { maximumFractionDigits: 2 })
    : '—';
const colors = [
  '#00717e',
  '#dd7134',
  '#33a57a',
  '#8b67b1',
  '#467cb8',
  '#a84f59',
];
function chartHtml(
  chart: ChartSpec,
  translate: (key: string) => string,
  empty: string,
) {
  if (chart.kind === 'bar') {
    const scale = Math.max(
      1,
      ...chart.series.flatMap((series) =>
        series.points.map((point) => Math.abs(point.value)),
      ),
    );
    return (
      chart.series
        .map(
          (series, index) =>
            `<h3>${escape(translate(series.nameKey))}</h3>${series.points.map((point) => `<div class="barrow"><div class="barlabel">${escape(point.label)} <b dir="ltr">${escape(number(point.value))}</b></div><div class="track"><div style="background:${colors[index % colors.length]};width:${Math.max(0, (Math.abs(point.value) / scale) * 100)}%"></div></div></div>`).join('')}`,
        )
        .join('') || `<p>${escape(empty)}</p>`
    );
  }
  if (chart.kind === 'donut') {
    const slices = chart.slices.filter(
      (slice) => Number.isFinite(slice.value) && slice.value > 0,
    );
    const total = slices.reduce((sum, slice) => sum + slice.value, 0);
    let offset = 0;
    const rings = slices
      .map((slice, index) => {
        const length = (slice.value / total) * 100;
        const result = `<circle cx="110" cy="110" r="75" fill="none" stroke="${colors[index % colors.length]}" stroke-width="32" pathLength="100" stroke-dasharray="${length} ${100 - length}" stroke-dashoffset="${-offset}" transform="rotate(-90 110 110)"/>`;
        offset += length;
        return result;
      })
      .join('');
    return total > 0
      ? `<svg viewBox="0 0 220 220" class="donut">${rings}</svg><table>${slices.map((slice, index) => `<tr><td><span style="color:${colors[index % colors.length]}">●</span> ${escape(slice.label)}</td><td dir="ltr">${escape(number(slice.value))} · ${number((slice.value / total) * 100)}%</td></tr>`).join('')}</table>`
      : `<p>${escape(empty)}</p>`;
  }
  const points = chart.points.filter(
    (point) => Number.isFinite(point.x) && Number.isFinite(point.y),
  );
  if (points.length < 2) return `<p>${escape(empty)}</p>`;
  const minX = Math.min(...points.map((point) => point.x)),
    maxX = Math.max(...points.map((point) => point.x));
  const minY = Math.min(0, ...points.map((point) => point.y)),
    maxY = Math.max(...points.map((point) => point.y), minY + 1);
  const line = points
    .map(
      (point) =>
        `${45 + ((point.x - minX) / Math.max(1, maxX - minX)) * 500},${190 - ((point.y - minY) / (maxY - minY)) * 165}`,
    )
    .join(' ');
  return `<svg viewBox="0 0 580 230" class="line" dir="ltr"><path d="M45 20 V190 H550" stroke="#b7c8ca" fill="none"/><polyline points="${line}" fill="none" stroke="#00717e" stroke-width="3"/><text x="5" y="25">${escape(number(maxY))}</text><text x="5" y="190">${escape(number(minY))}</text><text x="45" y="217">${escape(number(minX))}</text><text x="490" y="217">${escape(number(maxX))}</text></svg>${chart.unitKey ? `<p>${escape(translate(chart.unitKey))}</p>` : ''}<table>${points.map((point) => `<tr><td dir="ltr">${escape(number(point.x))}</td><td dir="ltr">${escape(number(point.y))}</td></tr>`).join('')}</table>`;
}
export function buildReportPdfHtml(input: ReportPdfInput) {
  const t = input.translate;
  const widgets = input.result.widgets
    .map((widget) => {
      const format = (value: number, unit?: string) =>
        widget.kind === 'distance'
          ? formatKm(
              value,
              unit === 'hours' ? 'hours' : unit === 'mi' ? 'mi' : 'km',
            )
          : widget.kind === 'volume'
            ? widget.key === 'totalEnergyKwh'
              ? `${number(value)} kWh`
              : `${formatFillAmount(value)} ${fillUnitSuffix()}`
            : fullValue(widget.kind, value, unit);
      const value = widget.byUnit?.length
        ? widget.byUnit
            .map(
              (row) =>
                `${row.unit}: ${row.value == null ? (input.tab === 'general' ? format(0, row.unit) : '—') : format(row.value, row.unit)}`,
            )
            .join(' · ')
        : widget.value == null
          ? input.tab === 'general'
            ? format(0, input.unit)
            : '—'
          : format(widget.value, input.unit);
      return `<div class="metric"><h2>${escape(t(`reports.widgets.${input.tab}.${widget.key}`))}</h2><strong dir="auto">${escape(value)}</strong></div>`;
    })
    .join('');
  return `<!doctype html><html dir="${input.rtl ? 'rtl' : 'ltr'}"><head><meta charset="utf-8"><title>${escape(input.title)}</title><style>
  @page{size:A4;margin:16mm}*{box-sizing:border-box}body{font-family:Arial,sans-serif;color:#19272b;font-size:12px;margin:0;line-height:1.5}header{border-bottom:3px solid #00717e;padding-bottom:14px;margin-bottom:18px}header small{color:#00717e;letter-spacing:2px}h1{font-size:24px;margin:5px 0}header p{margin:3px 0;color:#526369}.metrics{display:flex;flex-wrap:wrap;gap:10px}.metric{width:48%;padding:12px;border:1px solid #cedbdd;border-radius:12px;break-inside:avoid}.metric h2{font-size:11px;color:#526369;font-weight:normal;margin:0 0 8px}.metric strong{font-size:19px;overflow-wrap:anywhere}.chart{margin-top:20px;border-top:1px solid #cedbdd;padding-top:12px}h2{font-size:17px;break-after:avoid}h3{font-size:12px;margin:8px 0}.barrow{margin:8px 0;break-inside:avoid}.barlabel{display:flex;justify-content:space-between;gap:14px}.track{height:12px;background:#e9f0f1;border-radius:3px}.track div{height:12px;border-radius:3px;print-color-adjust:exact;-webkit-print-color-adjust:exact}svg{display:block;max-width:100%;break-inside:avoid}.donut{width:220px;margin:auto}.line{width:100%;max-height:230px}table{border-collapse:collapse;width:100%;font-size:11px}td{padding:6px;border-bottom:1px solid #e2e9eb;overflow-wrap:anywhere}tr{break-inside:avoid}footer{margin-top:24px;border-top:1px solid #cedbdd;padding-top:10px;color:#526369}body{print-color-adjust:exact;-webkit-print-color-adjust:exact}
  </style></head><body><header><small><span style="color:#127774">my</span><b style="color:#000">Movo</b></small><h1>${escape(input.title)}</h1><p>${escape(input.vehicle)}</p><p dir="auto">${escape(input.period)}</p><p>${escape(input.entries)}</p></header><div class="metrics">${widgets}</div>${input.result.charts.map((chart) => `<section class="chart"><h2>${escape(t(`reports.charts.${input.tab}.${chart.key}`))}</h2>${chartHtml(chart, t, input.empty)}</section>`).join('')}<footer><span style="color:#127774">my</span><b style="color:#000">Movo</b> · ${escape(input.vehicle)} · ${escape(input.period)}</footer></body></html>`;
}
