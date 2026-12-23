import { expect, it, jest } from '@jest/globals';
import {
  buildReportPdfHtml,
  type ReportPdfInput,
} from '@/reports/pdf-document';
jest.mock('@/components/reports/tile-metrics', () => ({
  fullValue: (_kind: string, value: number, unit?: string) =>
    `${value}${unit ? ` ${unit}` : ''}`,
}));
jest.mock('@/utils/format', () => ({
  formatFillAmount: (value: number) => String(value),
  fillUnitSuffix: () => 'L',
  formatKm: (value: number, unit: string) => `${value} ${unit}`,
}));
jest.mock('@/i18n/formatting', () => ({ getActiveLocaleTag: () => 'en-US' }));
const base: ReportPdfInput = {
  title: 'General report',
  vehicle: 'Selected car',
  period: '2026-10-01 – 2026-10-28',
  entries: '7 entries',
  tab: 'general',
  rtl: false,
  translate: (key) => key,
  empty: 'No data',
  result: { widgets: [], charts: [] },
};
it('exports the selected report, scope, period, all metrics and off-screen charts', () => {
  const html = buildReportPdfHtml({
    ...base,
    result: {
      widgets: [
        { key: 'balance', kind: 'money', value: -403.05 },
        {
          key: 'distanceTotal',
          kind: 'distance',
          value: null,
          byUnit: [
            { unit: 'km', value: 100, vehicleCount: 1 },
            { unit: 'mi', value: 50, vehicleCount: 1 },
          ],
        },
      ],
      charts: [
        {
          key: 'comparison',
          kind: 'bar',
          series: [
            { nameKey: 'Cost', points: [{ label: 'Car A', value: 403.05 }] },
          ],
        },
        {
          key: 'trend',
          kind: 'line',
          points: [
            { x: 1, y: 5 },
            { x: 2, y: 10 },
          ],
        },
        {
          key: 'split',
          kind: 'donut',
          slices: [{ label: 'Fuel', value: 100 }],
        },
      ],
    },
  });
  for (const text of [
    'Selected car',
    '2026-10-01',
    '7 entries',
    '-403.05',
    '100 km',
    '50 mi',
    'Car A',
    '403.05',
    'Fuel',
    'polyline',
    'circle',
  ])
    expect(html).toContain(text);
});
it('escapes user data and chart labels without allowing executable report content', () => {
  const html = buildReportPdfHtml({
    ...base,
    title: '<script>alert(1)</script>',
    vehicle: 'Car <img src=x onerror=alert(1)>',
    result: {
      widgets: [],
      charts: [
        {
          key: 'split',
          kind: 'donut',
          slices: [{ label: '<script>bad()</script>', value: 10 }],
        },
      ],
    },
  });
  expect(html).not.toContain('<script>');
  expect(html).not.toContain('<img');
  expect(html).toContain('&lt;script&gt;');
});
it('supports RTL and preserves zero versus missing data outside General', () => {
  expect(buildReportPdfHtml({ ...base, rtl: true })).toContain('dir="rtl"');
  const result = {
    widgets: [{ key: 'balance', kind: 'money' as const, value: null }],
    charts: [],
  };
  expect(buildReportPdfHtml({ ...base, result })).toContain(
    '<strong dir="auto">0</strong>',
  );
  expect(buildReportPdfHtml({ ...base, result, tab: 'income' })).toContain(
    '<strong dir="auto">—</strong>',
  );
});
it('uses the selected vehicle odometer unit when the metric has no fleet breakdown', () => {
  const html = buildReportPdfHtml({
    ...base,
    unit: 'mi',
    result: {
      widgets: [{ key: 'distanceTotal', kind: 'distance', value: 50 }],
      charts: [],
    },
  });
  expect(html).toContain('<strong dir="auto">50 mi</strong>');
});
