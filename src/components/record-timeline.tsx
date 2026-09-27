import Ionicons from '@expo/vector-icons/Ionicons';
import { useEffect, useMemo, useState } from 'react';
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

export type TimelineItem =
  | { kind: 'fuel'; log: FuelLog }
  | { kind: 'expense'; expense: Expense }
  | { kind: 'service'; record: MaintenanceRecord }
  | { kind: 'checklist'; run: ChecklistRun };

type TimelineProps = {
  items: TimelineItem[];
  unit?: OdometerUnit;
  onPress: (item: TimelineItem) => void;
  onDelete: (item: TimelineItem) => void;
  onView: (item: TimelineItem) => void;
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
  }
}

export function itemDate(item: TimelineItem): string {
  switch (item.kind) {
    case 'fuel':
      return item.log.date;
    case 'expense':
      return item.expense.date;
    case 'service':
      return item.record.date;
    case 'checklist':
      return item.run.date;
  }
}

export function itemDateTime(item: TimelineItem): string {
  switch (item.kind) {
    case 'fuel':
      return `${item.log.date} ${item.log.time ?? '00:00'}`;
    case 'expense':
      return `${item.expense.date} ${item.expense.time ?? '00:00'}`;
    case 'service':
      return `${item.record.date} ${item.record.time ?? '00:00'}`;
    case 'checklist':
      return `${item.run.date} ${item.run.time ?? '00:00'}`;
  }
}

function itemKey(item: TimelineItem): string {
  switch (item.kind) {
    case 'fuel':
      return `fuel-${item.log.id}`;
    case 'expense':
      return `expense-${item.expense.id}`;
    case 'service':
      return `service-${item.record.id}`;
    case 'checklist':
      return `checklist-${item.run.id}`;
  }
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
  }
}

function itemTotal(item: TimelineItem): string {
  switch (item.kind) {
    case 'fuel':
      return formatMoney(item.log.cost);
    case 'expense':
      return formatMoney(item.expense.amount);
    case 'service':
      return formatMoney(item.record.totalCost);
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

function ChecklistDetails({ run }: { run: ChecklistRun }) {
  const { palette } = useAppTheme();
  return (
    <>
      {run.items.map((item) => (
        <View key={item.id} className="flex-row items-center gap-2 py-1">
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
        </View>
      ))}
      {run.notes ? (
        <Text className="mt-1 font-sans text-sm text-foreground-muted">
          {run.notes}
        </Text>
      ) : null}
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
}: {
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
      <View className="w-12 items-center">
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
              <View className="flex-row items-center justify-between gap-2">
                <Text
                  className="flex-1 font-sans-semibold text-base text-foreground"
                  numberOfLines={1}
                >
                  {itemTitle(item, t)}
                </Text>
                <Text className="font-mono-semibold text-base text-foreground">
                  {itemTotal(item)}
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
              ) : (
                <ChecklistDetails run={item.run} />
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
  unit,
  onPress,
  onDelete,
  onView,
}: TimelineProps) {
  useSettingsSnapshot();
  const { palette } = useAppTheme();
  const { isRTL } = useAppTranslation();
  const [expandedKey, setExpandedKey] = useState<string | null>(null);

  const fuelEfficiency = useMemo(() => {
    const logs = items
      .filter((i): i is { kind: 'fuel'; log: FuelLog } => i.kind === 'fuel')
      .map((i) => i.log);
    return computeFuelEfficiency(logs);
  }, [items]);

  // Derived from the theme border so the dashed spine stays visible in both schemes.
  const spineColor = hexWithAlpha(palette.border, 0.85);

  return (
    <View className="relative">
      <View
        className="absolute bottom-4 top-6 w-[2px] rounded-full bg-background-elevated"
        style={isRTL ? { right: 23 } : { left: 23 }}
      />
      <View
        className="absolute bottom-4 top-6"
        style={
          isRTL
            ? {
                right: 23.5,
                width: 1,
                borderStyle: 'dashed',
                borderRightWidth: 1,
                borderRightColor: spineColor,
              }
            : {
                left: 23.5,
                width: 1,
                borderStyle: 'dashed',
                borderLeftWidth: 1,
                borderLeftColor: spineColor,
              }
        }
      />
      {items.map((item) => {
        const key = itemKey(item);
        const open = expandedKey === key;
        return (
          <TimelineRow
            key={key}
            item={item}
            expanded={open}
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
          />
        );
      })}
    </View>
  );
}
