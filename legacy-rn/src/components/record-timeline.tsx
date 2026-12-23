import { LOG_LIST_BANNER_ID } from '@/ads/config';
import { InlineAdBanner } from '@/ads/dashboard-banner';
import { monthlyRecaps } from '@/utils/monthly-recap';
import { todayISO } from '@/utils/date';
import {
  activityDate as itemDate,
  activityId,
  type TimelineItem,
} from '@/db/activity';
import { Svg, Line } from '@/lib/svg';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useEffect, useMemo, useRef, useState } from 'react';
import { Animated, LayoutAnimation, Pressable, Text, View } from 'react-native';

import type { Expense } from '@/db/expenses';
import type { FuelLog } from '@/db/fuelLogs';
import type { MaintenanceRecord } from '@/db/maintenance';
import type { ChecklistRun } from '@/db/checklists';
import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import type { OdometerUnit } from '@/db/settings';
import { hexWithAlpha, type Palette } from '@/lib/theme';
import {
  convertLiters,
  convertPricePerFillUnit,
  fillUnitSuffix,
  formatEfficiency,
  formatKm,
  formatMoney,
  formatPrice,
  formatTypeName,
  fuelTypeLabel,
  ltrIsolate,
} from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import type { TFunction } from 'i18next';

export {
  activityDate as itemDate,
  activityDateTime as itemDateTime,
} from '@/db/activity';
export type { TimelineItem } from '@/db/activity';

type TimelineProps = {
  items: TimelineItem[];
  recapItems?: TimelineItem[];
  showMonthlyRecaps?: boolean;
  adPlacement?: { offset: number; total: number };
  unit?: OdometerUnit;
  onPress: (item: TimelineItem) => void;
  onDelete: (item: TimelineItem) => void;
  onView: (item: TimelineItem) => void;
  onChecklistToggle?: (
    runId: number,
    itemId: number,
    checked: boolean,
  ) => Promise<void>;
};

function typeMeta(
  kind: TimelineItem['kind'],
  palette: Palette,
): { icon: keyof typeof Ionicons.glyphMap; color: string } {
  switch (kind) {
    case 'fuel':
      return { icon: 'water', color: palette.brand };
    case 'expense':
      return { icon: 'receipt', color: palette.teal };
    case 'service':
      return { icon: 'construct', color: palette.slate };
    case 'checklist':
      return { icon: 'checkbox', color: palette.teal };
    case 'reminder':
      return { icon: 'notifications', color: palette.amber };
    case 'reading':
      return { icon: 'speedometer', color: palette.live };
    case 'route':
      return { icon: 'git-branch', color: palette.brand };
    case 'income':
      return { icon: 'cash', color: palette.live };
  }
}

function itemKey(item: TimelineItem): string {
  return `${item.kind}-${activityId(item)}`;
}

function itemTitle(item: TimelineItem, t: TFunction): string {
  switch (item.kind) {
    case 'fuel':
      // Named after the fuel type that was logged, translated when known.
      return (
        fuelTypeLabel(item.log.fuelType) ||
        item.log.station ||
        t('maintenance.timeline.fuelStop')
      );
    case 'expense':
      return formatTypeName(item.expense.categories) || item.expense.category;
    case 'service':
      return (
        formatTypeName(item.record.serviceTypes) || item.record.serviceType
      );
    case 'checklist':
      return item.run.templateName ?? t('maintenance.timeline.checklist');
    case 'reminder':
      return item.reminder.title;
    case 'reading':
      return t('maintenance.recordTypes.reading');
    case 'route':
      return (
        item.route.reason ||
        item.route.cargoType ||
        t('maintenance.recordTypes.route')
      );
    case 'income':
      return item.income.source || t('maintenance.recordTypes.income');
  }
}

function itemOdometer(item: TimelineItem): number | null {
  switch (item.kind) {
    case 'fuel':
      return item.log.odometer;
    case 'expense':
      return item.expense.odometer;
    case 'service':
      return item.record.odometer;
    case 'checklist':
      return null;
    case 'reminder':
      return null;
    case 'reading':
      return item.reading.odometer;
    case 'route':
      return item.route.endOdometer ?? item.route.startOdometer;
    case 'income':
      return item.income.odometer;
  }
}

function itemTotal(
  item: TimelineItem,
  t: TFunction,
  unit?: OdometerUnit,
): string {
  switch (item.kind) {
    case 'fuel':
      return formatMoney(item.log.cost);
    case 'expense':
      return formatMoney(item.expense.amount);
    case 'service':
      return formatMoney(item.record.totalCost);
    case 'reading':
      return formatKm(item.reading.odometer, unit);
    case 'route':
      return formatKm(item.route.distance, unit);
    case 'income':
      return formatMoney(item.income.amount);
    case 'reminder':
      return t(`maintenance.activityStatus.${item.reminder.status}`);
    case 'checklist': {
      const done = item.run.items.filter((i) => i.checked).length;
      return `${done}/${item.run.items.length}`;
    }
  }
}

function computeFuelEfficiency(logs: FuelLog[]): Map<number, number | null> {
  const sorted = [...logs].sort((a, b) =>
    a.date === b.date ? a.id - b.id : a.date.localeCompare(b.date),
  );
  const map = new Map<number, number | null>();
  let prev: FuelLog | null = null;
  for (const log of sorted) {
    let eff: number | null = null;
    if (log.liters > 0) {
      if (
        log.odometer != null &&
        prev?.odometer != null &&
        log.odometer > prev.odometer
      ) {
        const km = log.odometer - prev.odometer;
        eff = Math.round((log.liters * 100 * 10) / km) / 10;
      }
      prev = log;
    }
    map.set(log.id, eff);
  }
  return map;
}

function DetailRow({ label, value }: { label: string; value: string }) {
  const { isRTL } = useAppTranslation();
  return (
    <View className="flex-row items-center justify-between gap-4 py-1">
      <Text className="font-sans text-sm text-foreground-muted">{label}</Text>
      <Text
        className="flex-1 font-mono-medium text-sm text-foreground"
        style={{ textAlign: isRTL ? 'left' : 'right' }}
        numberOfLines={2}
      >
        {value}
      </Text>
    </View>
  );
}

function FuelDetails({
  log,
  efficiency,
}: {
  log: FuelLog;
  efficiency: number | null;
}) {
  const { t } = useAppTranslation();
  const isCharge = log.fuelType === 'Electric';
  if (isCharge) {
    const typeLabels: Record<string, string> = {
      slow: t('maintenance.fuelForm.chargingSlow'),
      fast: t('maintenance.fuelForm.chargingFast'),
      rapid: t('maintenance.fuelForm.chargingRapid'),
      ultra_rapid: t('maintenance.fuelForm.chargingUltra'),
    };
    return (
      <>
        <DetailRow
          label={t('maintenance.card.type')}
          value={t('maintenance.card.electricCharge')}
        />
        {log.chargingType ? (
          <DetailRow
            label={t('maintenance.fuelForm.chargingType')}
            value={typeLabels[log.chargingType] ?? log.chargingType}
          />
        ) : null}
        {log.chargingLocation ? (
          <DetailRow
            label={t('maintenance.fuelForm.chargingLocation')}
            value={
              log.chargingLocation === 'home'
                ? t('maintenance.logView.locationHome')
                : t('maintenance.logView.locationPublic')
            }
          />
        ) : null}
        {log.chargingKwh != null ? (
          <DetailRow
            label={t('maintenance.logView.energy')}
            value={`${log.chargingKwh.toFixed(2)} kWh`}
          />
        ) : null}
        {log.chargingSpeedKw != null ? (
          <DetailRow
            label={t('maintenance.logView.speed')}
            value={`${log.chargingSpeedKw.toFixed(1)} kW`}
          />
        ) : null}
        {log.chargingDurationMin != null ? (
          <DetailRow
            label={t('maintenance.logView.duration')}
            value={`${log.chargingDurationMin} min`}
          />
        ) : null}
        {log.chargingCostPerKwh != null ? (
          <DetailRow
            label={t('maintenance.logView.costPerKwh')}
            value={formatMoney(log.chargingCostPerKwh)}
          />
        ) : null}
        {log.chargingStation ? (
          <DetailRow
            label={t('maintenance.logView.chargingStation')}
            value={log.chargingStation}
          />
        ) : null}
        {log.chargingNetwork ? (
          <DetailRow
            label={t('maintenance.fuelForm.chargingNetwork')}
            value={log.chargingNetwork}
          />
        ) : null}
        {log.batteryCapacityKwh != null ? (
          <DetailRow
            label={t('maintenance.logView.batteryCapacity')}
            value={`${log.batteryCapacityKwh.toFixed(1)} kWh`}
          />
        ) : null}
        <DetailRow
          label={t('maintenance.logView.chargingCost')}
          value={formatMoney(log.cost)}
        />
      </>
    );
  }
  return (
    <>
      <DetailRow
        label={t('maintenance.card.litersFilled')}
        value={`${convertLiters(log.liters).toFixed(2)} ${fillUnitSuffix()}`}
      />
      <DetailRow
        label={t('maintenance.card.pricePerUnit')}
        value={
          log.pricePerLiter != null
            ? formatPrice(convertPricePerFillUnit(log.pricePerLiter))
            : '—'
        }
      />
      <DetailRow
        label={t('maintenance.card.totalCost')}
        value={formatMoney(log.cost)}
      />
      <DetailRow
        label={t('maintenance.card.efficiency')}
        value={efficiency != null ? formatEfficiency(efficiency) : '—'}
      />
    </>
  );
}

function ExpenseDetails({ expense }: { expense: Expense }) {
  const { t } = useAppTranslation();
  return (
    <>
      <DetailRow
        label={t('maintenance.card.category')}
        value={expense.category}
      />
      <DetailRow
        label={t('maintenance.card.amount')}
        value={formatMoney(expense.amount)}
      />
      <DetailRow
        label={t('maintenance.card.note')}
        value={
          expense.notes ?? expense.description ?? t('maintenance.card.noNote')
        }
      />
    </>
  );
}

function ServiceDetails({
  record,
  unit,
}: {
  record: MaintenanceRecord;
  unit?: OdometerUnit;
}) {
  const { t } = useAppTranslation();
  return (
    <>
      <DetailRow
        label={t('maintenance.card.cost')}
        value={formatMoney(record.totalCost)}
      />
      <DetailRow
        label={t('maintenance.card.odometer')}
        value={record.odometer != null ? formatKm(record.odometer, unit) : '—'}
      />
      {record.description ? (
        <Text className="mt-1 font-sans text-sm text-foreground-muted">
          {record.description}
        </Text>
      ) : null}
    </>
  );
}

export function ChecklistDetails({
  run,
  onToggle,
}: {
  run: ChecklistRun;
  onToggle?: (itemId: number, checked: boolean) => Promise<void>;
}) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const [busy, setBusy] = useState(false);
  const [failed, setFailed] = useState(false);
  const writing = useRef(false);
  async function toggle(itemId: number, checked: boolean) {
    if (!onToggle || writing.current) return;
    writing.current = true;
    setBusy(true);
    setFailed(false);
    try {
      await onToggle(itemId, checked);
    } catch {
      setFailed(true);
    } finally {
      writing.current = false;
      setBusy(false);
    }
  }
  return (
    <>
      {run.items.map((item) => (
        <Pressable
          key={item.id}
          accessibilityRole="checkbox"
          accessibilityLabel={item.label}
          accessibilityState={{
            checked: item.checked,
            disabled: !onToggle || busy,
          }}
          disabled={!onToggle || busy}
          onPress={() => void toggle(item.id, !item.checked)}
          className="min-h-11 flex-row items-center gap-2 py-2"
        >
          <Ionicons
            name={item.checked ? 'checkmark-circle' : 'ellipse-outline'}
            size={18}
            color={item.checked ? palette.teal : palette.foregroundMuted}
          />
          <Text
            className={`flex-1 font-sans text-sm ${
              item.checked
                ? 'text-foreground-muted line-through'
                : 'text-foreground'
            }`}
          >
            {item.label}
          </Text>
        </Pressable>
      ))}
      {failed && (
        <Text
          accessibilityRole="alert"
          className="font-sans text-xs text-danger"
        >
          {t('common.listSelect.saveFailed')}
        </Text>
      )}
      {run.notes ? (
        <Text className="mt-1 font-sans text-sm text-foreground-muted">
          {run.notes}
        </Text>
      ) : null}
    </>
  );
}

export type ExtraActivity = Extract<
  TimelineItem,
  { kind: 'reminder' | 'reading' | 'route' | 'income' }
>;
export function ExtraActivityDetails({
  item,
  unit,
  places = [],
  driverName,
}: {
  item: ExtraActivity;
  unit?: OdometerUnit;
  places?: { id: number; name: string }[];
  driverName?: string | null;
}) {
  const { t } = useAppTranslation();
  let details: { label: string; value: string }[] = [];
  if (item.kind === 'reminder') {
    const record = item.reminder;
    details = [
      {
        label: t('maintenance.activity.status'),
        value: t(`maintenance.activityStatus.${record.status}`),
      },
      ...(record.dueDate
        ? [{ label: t('maintenance.activity.dueDate'), value: record.dueDate }]
        : []),
      ...(record.dueOdometer != null
        ? [
            {
              label: t('maintenance.card.odometer'),
              value: formatKm(record.dueOdometer, unit),
            },
          ]
        : []),
      ...(record.description
        ? [{ label: t('maintenance.card.note'), value: record.description }]
        : []),
    ];
  } else if (item.kind === 'reading') {
    details = [
      {
        label: t('maintenance.card.odometer'),
        value: formatKm(item.reading.odometer, unit),
      },
      ...(item.reading.notes
        ? [{ label: t('maintenance.card.note'), value: item.reading.notes }]
        : []),
    ];
  } else if (item.kind === 'income') {
    const record = item.income;
    details = [
      { label: t('maintenance.income.source'), value: record.source },
      {
        label: t('maintenance.income.amount'),
        value: formatMoney(record.amount),
      },
      ...(record.paymentMethod
        ? [
            {
              label: t('maintenance.income.paymentMethod'),
              value: record.paymentMethod,
            },
          ]
        : []),
      ...(record.description || record.notes
        ? [
            {
              label: t('maintenance.card.note'),
              value: [record.description, record.notes]
                .filter(Boolean)
                .join(' / '),
            },
          ]
        : []),
    ];
  } else {
    const record = item.route;
    details = [
      {
        label: t('maintenance.activity.distance'),
        value: formatKm(record.distance, unit),
      },
      ...(record.startDate
        ? [
            {
              label: t('maintenance.activity.start'),
              value: `${record.startDate} ${record.startTime ?? ''}`,
            },
          ]
        : []),
      ...(record.endDate
        ? [
            {
              label: t('maintenance.activity.end'),
              value: `${record.endDate} ${record.endTime ?? ''}`,
            },
          ]
        : []),
      ...(
        [
          ['origin', record.originPlaceId],
          ['destination', record.destPlaceId],
        ] as const
      ).flatMap(([key, id]) => {
        const place = places.find((p) => p.id === id);
        return place
          ? [{ label: t(`maintenance.activity.${key}`), value: place.name }]
          : [];
      }),
      ...(record.reason
        ? [{ label: t('maintenance.routeForm.reason'), value: record.reason }]
        : []),
      ...(record.notes
        ? [{ label: t('maintenance.card.note'), value: record.notes }]
        : []),
    ];
  }
  if (driverName)
    details.push({
      label: t('maintenance.activity.driver'),
      value: driverName,
    });
  return (
    <>
      {details.map((detail, index) => (
        <DetailRow key={`${index}-${detail.label}`} {...detail} />
      ))}
    </>
  );
}

function Actions({
  onView,
  onEdit,
  onDelete,
}: {
  onView: () => void;
  onEdit: () => void;
  onDelete: () => void;
}) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  return (
    <View className="mt-3 flex-row gap-2 border-t border-border pt-3">
      <Pressable
        accessibilityRole="button"
        accessibilityLabel={t('common.view')}
        onPress={onView}
        className="flex-1 flex-row items-center justify-center gap-1.5 rounded-full border border-brand/40 bg-brand/10 py-2.5 active:opacity-70"
      >
        <Ionicons name="eye-outline" size={15} color={palette.brand} />
        <Text className="font-sans-semibold text-sm text-brand">
          {t('common.view')}
        </Text>
      </Pressable>
      <Pressable
        accessibilityRole="button"
        onPress={onEdit}
        className="flex-1 flex-row items-center justify-center gap-1.5 rounded-full border border-border bg-background-elevated py-2.5 active:opacity-70"
      >
        <Ionicons name="create-outline" size={15} color={palette.foreground} />
        <Text className="font-sans-semibold text-sm text-foreground">
          {t('common.edit')}
        </Text>
      </Pressable>
      <Pressable
        accessibilityRole="button"
        onPress={onDelete}
        className="flex-1 flex-row items-center justify-center gap-1.5 rounded-full border border-danger/30 bg-danger/10 py-2.5 active:opacity-70"
      >
        <Ionicons name="trash-outline" size={15} color={palette.danger} />
        <Text className="font-sans-semibold text-sm text-danger">
          {t('common.delete')}
        </Text>
      </Pressable>
    </View>
  );
}

function TimelineRow({
  item,
  expanded,
  efficiency,
  unit,
  onToggle,
  onEdit,
  onDelete,
  onView,
  connectNext,
  nextExpanded,
  onChecklistToggle,
}: {
  onChecklistToggle?: TimelineProps['onChecklistToggle'];
  connectNext: boolean;
  nextExpanded: boolean;
  item: TimelineItem;
  expanded: boolean;
  efficiency: number | null;
  unit?: OdometerUnit;
  onToggle: () => void;
  onEdit: () => void;
  onDelete: () => void;
  onView: () => void;
}) {
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
  const meta = typeMeta(item.kind, palette);
  const [spin] = useState(() => new Animated.Value(0));
  const odometer = itemOdometer(item);

  useEffect(() => {
    Animated.spring(spin, {
      toValue: expanded ? 1 : 0,
      useNativeDriver: false,
      friction: 8,
    }).start();
  }, [expanded, spin]);

  return (
    <View className="flex-row items-start">
      <View className="w-12 items-center self-stretch">
        {connectNext ? (
          <View
            pointerEvents="none"
            accessible={false}
            style={{
              position: 'absolute',
              top: expanded ? 40 : 44,
              bottom: nextExpanded ? 0 : -8,
              width: 12,
              left: 18,
              overflow: 'hidden',
              backgroundColor: palette.backgroundElevated,
              borderLeftWidth: 1,
              borderRightWidth: 1,
              borderColor: hexWithAlpha(palette.foregroundMuted, 0.4),
            }}
          >
            <Svg width="10" height="100%">
              <Line
                x1="5"
                x2="5"
                y1="0"
                y2="100%"
                stroke={palette.foregroundMuted}
                strokeWidth={2}
                strokeDasharray="6 5"
              />
            </Svg>
          </View>
        ) : null}
        <View
          className={`items-center justify-center rounded-full ${
            expanded ? 'h-10 w-10 border-2' : 'mt-2 h-9 w-9 border'
          }`}
          style={{
            backgroundColor: `${meta.color}1F`,
            borderColor: expanded ? meta.color : `${meta.color}44`,
          }}
        >
          <Ionicons name={meta.icon} size={16} color={meta.color} />
        </View>
      </View>
      <View className="flex-1 pb-3">
        <View className="overflow-hidden rounded-2xl border border-border bg-card">
          <Pressable
            accessibilityRole="button"
            accessibilityState={{ expanded }}
            onPress={onToggle}
            className="flex-row items-center gap-3 p-4 active:opacity-80"
          >
            <View className="flex-1 gap-0.5">
              <Text
                className="font-sans-semibold text-[10px] uppercase tracking-wider"
                style={{ color: meta.color }}
              >
                {t(`maintenance.recordTypes.${item.kind}`)}
              </Text>
              <View className="flex-row items-center justify-between gap-2">
                <Text
                  className="flex-1 font-sans-semibold text-base text-foreground"
                  numberOfLines={1}
                >
                  {itemTitle(item, t)}
                </Text>
                <Text className="font-mono-semibold text-base text-foreground">
                  {itemTotal(item, t, unit)}
                </Text>
              </View>
              <Text className="font-mono text-xs text-foreground-muted">
                {ltrIsolate(
                  `${itemDate(item)}${odometer != null ? ` · ${formatKm(odometer, unit)}` : ''}`,
                )}
              </Text>
            </View>
            <Animated.View
              style={{
                transform: [
                  {
                    rotate: spin.interpolate({
                      inputRange: [0, 1],
                      outputRange: isRTL
                        ? ['0deg', '-90deg']
                        : ['0deg', '90deg'],
                    }),
                  },
                ],
              }}
            >
              <Ionicons
                name={isRTL ? 'chevron-back' : 'chevron-forward'}
                size={20}
                color={palette.foregroundMuted}
              />
            </Animated.View>
          </Pressable>
          {expanded ? (
            <View className="border-t border-border px-4 pb-4 pt-1">
              {item.kind === 'fuel' ? (
                <FuelDetails log={item.log} efficiency={efficiency} />
              ) : item.kind === 'expense' ? (
                <ExpenseDetails expense={item.expense} />
              ) : item.kind === 'service' ? (
                <ServiceDetails record={item.record} unit={unit} />
              ) : item.kind === 'checklist' ? (
                <ChecklistDetails
                  run={item.run}
                  onToggle={
                    onChecklistToggle
                      ? (itemId, checked) =>
                          onChecklistToggle(item.run.id, itemId, checked)
                      : undefined
                  }
                />
              ) : (
                <ExtraActivityDetails item={item} unit={unit} />
              )}
              <Actions onView={onView} onEdit={onEdit} onDelete={onDelete} />
            </View>
          ) : null}
        </View>
      </View>
    </View>
  );
}

export function RecordTimeline({
  items,
  recapItems = items,
  showMonthlyRecaps = false,
  adPlacement,
  unit,
  onPress,
  onDelete,
  onView,
  onChecklistToggle,
}: TimelineProps) {
  useSettingsSnapshot();
  const { t, currentLanguage } = useAppTranslation();
  const recaps = monthlyRecaps(recapItems, todayISO(), unit);
  const [expandedKey, setExpandedKey] = useState<string | null>(null);

  const fuelEfficiency = useMemo(() => {
    const logs = items
      .filter((i): i is { kind: 'fuel'; log: FuelLog } => i.kind === 'fuel')
      .map((i) => i.log);
    return computeFuelEfficiency(logs);
  }, [items]);

  return (
    <View className="relative">
      {items.map((item, index) => {
        const key = itemKey(item);
        const open = expandedKey === key;
        const position = (adPlacement?.offset ?? 0) + index + 1;
        const showAd =
          adPlacement && position % 5 === 0 && position < adPlacement.total;
        const month = itemDate(item).slice(0, 7);
        const recap =
          showMonthlyRecaps &&
          (index === 0 || itemDate(items[index - 1]).slice(0, 7) !== month)
            ? recaps.get(month)
            : null;
        return (
          <View key={key}>
            {recap && (
              <View className="mb-4 ml-12 gap-2 rounded-2xl border border-border bg-background-elevated p-4">
                <Text className="font-sans-semibold text-xs uppercase tracking-wider text-foreground-muted">
                  {new Date(`${month}-01T12:00:00`).toLocaleDateString(
                    currentLanguage,
                    { month: 'long', year: 'numeric' },
                  )}
                </Text>
                <Text className="font-mono-medium text-sm text-foreground">
                  {[
                    formatMoney(recap.spend),
                    recap.distance == null
                      ? null
                      : formatKm(recap.distance, unit),
                    recap.efficiency == null
                      ? null
                      : formatEfficiency(recap.efficiency),
                  ]
                    .filter(Boolean)
                    .join(' · ')}
                </Text>
                <Text className="font-sans text-xs text-foreground-muted">
                  {t('maintenance.monthlyRecap.summary')}
                </Text>
                {recap.income > 0 && (
                  <Text className="font-mono text-xs text-foreground">
                    {t('maintenance.monthlyRecap.income', {
                      value: formatMoney(recap.income),
                    })}
                  </Text>
                )}
                {recap.change != null && (
                  <Text className="font-sans text-xs text-foreground-muted">
                    {t(
                      Math.abs(recap.change) < 0.05
                        ? 'maintenance.monthlyRecap.same'
                        : recap.change < 0
                          ? 'maintenance.monthlyRecap.better'
                          : 'maintenance.monthlyRecap.worse',
                      { percent: Math.abs(recap.change).toFixed(1) },
                    )}
                  </Text>
                )}
              </View>
            )}
            <TimelineRow
              key={key}
              item={item}
              expanded={open}
              connectNext={index < items.length - 1}
              nextExpanded={
                index < items.length - 1 &&
                expandedKey === itemKey(items[index + 1])
              }
              unit={unit}
              efficiency={
                item.kind === 'fuel'
                  ? (fuelEfficiency.get(item.log.id) ?? null)
                  : null
              }
              onToggle={() => {
                LayoutAnimation.configureNext(
                  LayoutAnimation.Presets.easeInEaseOut,
                );
                setExpandedKey(open ? null : key);
              }}
              onEdit={() => onPress(item)}
              onDelete={() => onDelete(item)}
              onView={() => onView(item)}
              onChecklistToggle={onChecklistToggle}
            />
            {showAd ? <InlineAdBanner unitId={LOG_LIST_BANNER_ID} /> : null}
          </View>
        );
      })}
    </View>
  );
}
