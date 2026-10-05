/**
 * Reports Center — global filter bar.
 *
 * The date preset and vehicle scope apply to ALL seven tabs, so they live here
 * rather than inside any report. That is the whole point of the Reports
 * Center: switch from Refueling to Expense and the period and vehicle stay put,
 * which is only possible if the filter is owned above the tabs.
 *
 * Deliberately NOT reusing `VehicleDropdown`: its callback is
 * `(id: number) => void`, which cannot express "All vehicles". Scope is a
 * distinct concept from "which vehicle is selected" elsewhere in the app, so
 * it gets a dedicated control.
 */
import Ionicons from '@expo/vector-icons/Ionicons';
import { Pressable, ScrollView, Text, View } from 'react-native';

import { DateField } from '@/components/date-field';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import type { RangeKey } from '@/utils/record-filter';

import type { ReportVehicle, VehicleScope } from '@/reports/types';

/** The 8 presets the spec requires. `all` is intentionally absent. */
const PRESETS: { key: RangeKey; labelKey: string }[] = [
  { key: 'today', labelKey: 'common.timeRange.today' },
  { key: 'week', labelKey: 'common.timeRange.thisWeek' },
  { key: 'currentMonth', labelKey: 'common.timeRange.currentMonth' },
  { key: 'prevMonth', labelKey: 'common.timeRange.previousMonth' },
  { key: 'last3', labelKey: 'common.timeRange.last3Months' },
  { key: 'last6', labelKey: 'common.timeRange.last6Months' },
  { key: 'currentYear', labelKey: 'common.timeRange.currentYear' },
  { key: 'custom', labelKey: 'common.timeRange.customRange' },
];

type FilterBarProps = {
  range: RangeKey;
  onRange: (range: RangeKey) => void;
  customStart: string;
  onCustomStart: (value: string) => void;
  customEnd: string;
  onCustomEnd: (value: string) => void;
  vehicles: ReportVehicle[];
  scope: VehicleScope;
  onScope: (scope: VehicleScope) => void;
};

export function ReportFilterBar({
  range,
  onRange,
  customStart,
  onCustomStart,
  customEnd,
  onCustomEnd,
  vehicles,
  scope,
  onScope,
}: FilterBarProps) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();

  const chip = (active: boolean) =>
    `rounded-full px-3 py-1.5 active:opacity-70 ${
      active ? 'bg-brand' : 'bg-background-elevated'
    }`;

  return (
    <View className="gap-2">
      <ScrollView
        horizontal
        showsHorizontalScrollIndicator={false}
        contentContainerClassName="gap-2 pr-4"
      >
        {PRESETS.map((preset) => {
          const active = range === preset.key;
          return (
            <Pressable
              key={preset.key}
              accessibilityRole="button"
              accessibilityState={{ selected: active }}
              onPress={() => onRange(preset.key)}
              className={chip(active)}
            >
              <View className="flex-row items-center gap-1.5">
                {preset.key === 'custom' ? (
                  <Ionicons
                    name="calendar-outline"
                    size={13}
                    color={active ? palette.onBrand : palette.foregroundMuted}
                  />
                ) : null}
                <Text
                  className={
                    active
                      ? 'font-sans-semibold text-xs text-on-brand'
                      : 'font-sans-medium text-xs text-foreground-muted'
                  }
                >
                  {t(preset.labelKey)}
                </Text>
              </View>
            </Pressable>
          );
        })}
      </ScrollView>

      <ScrollView
        horizontal
        showsHorizontalScrollIndicator={false}
        contentContainerClassName="gap-2 pr-4"
      >
        <Pressable
          accessibilityRole="button"
          accessibilityState={{ selected: scope.kind === 'all' }}
          onPress={() => onScope({ kind: 'all' })}
          className={chip(scope.kind === 'all')}
        >
          <Text
            className={
              scope.kind === 'all'
                ? 'font-sans-semibold text-xs text-on-brand'
                : 'font-sans-medium text-xs text-foreground-muted'
            }
          >
            {t('reports.filters.allVehicles')}
          </Text>
        </Pressable>
        {vehicles.map((vehicle) => {
          const active = scope.kind === 'vehicle' && scope.id === vehicle.id;
          return (
            <Pressable
              key={vehicle.id}
              accessibilityRole="button"
              accessibilityState={{ selected: active }}
              onPress={() => onScope({ kind: 'vehicle', id: vehicle.id })}
              className={chip(active)}
            >
              <Text
                numberOfLines={1}
                className={
                  active
                    ? 'font-sans-semibold text-xs text-on-brand'
                    : 'font-sans-medium text-xs text-foreground-muted'
                }
              >
                {vehicle.name ?? t('reports.vehicle.unnamed')}
              </Text>
            </Pressable>
          );
        })}
      </ScrollView>

      {range === 'custom' ? (
        <View className="flex-row gap-2">
          <View className="flex-1">
            <DateField
              label={t('common.timeRange.startDate')}
              value={customStart}
              onChange={onCustomStart}
            />
          </View>
          <View className="flex-1">
            <DateField
              label={t('common.timeRange.endDate')}
              value={customEnd}
              onChange={onCustomEnd}
            />
          </View>
        </View>
      ) : null}
    </View>
  );
}
