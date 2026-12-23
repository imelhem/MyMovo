/**
 * Reports Center — period selector.
 *
 * Replaces the always-visible row of period chips. Eight chips ate a whole
 * screenful before any data appeared; this collapses them into one summary card
 * that states what is currently selected and opens the same choices on tap.
 *
 * NOTHING ABOUT THE FILTER CHANGES
 * --------------------------------
 * `range` / `customStart` / `customEnd` are owned by the screen and written
 * through the same callbacks the chips used, so `rangeBounds()` receives
 * exactly what it received before. The 8 presets are the same `RangeKey` values
 * with the same i18n keys as `common.timeRange.*`.
 *
 * The entry count is a count of rows ALREADY loaded in the dataset -- not a new
 * metric and not a new query. It is labelled with the same period the resolver
 * uses, so "13 entries (2026-09-01 - 2026-09-30)" always describes the data on
 * screen.
 */
import Ionicons from '@expo/vector-icons/Ionicons';
import { useState } from 'react';
import { Modal, Pressable, ScrollView, Text, View } from 'react-native';

import { DateField } from '@/components/date-field';
import { ThemeScope } from '@/components/theme-scope';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { rangeBounds, type RangeKey } from '@/utils/record-filter';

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

type Props = {
  range: RangeKey;
  onRange: (range: RangeKey) => void;
  customStart: string;
  onCustomStart: (value: string) => void;
  customEnd: string;
  onCustomEnd: (value: string) => void;
  /** Rows already present in the loaded dataset. */
  entryCount: number;
};

export function PeriodSelector({
  range,
  onRange,
  customStart,
  onCustomStart,
  customEnd,
  onCustomEnd,
  entryCount,
}: Props) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const [open, setOpen] = useState(false);

  // Read the bounds from the SAME resolver the dataset loader uses, so the
  // label can never disagree with the filter that produced the data.
  const bounds = rangeBounds(range, customStart.trim(), customEnd.trim());

  return (
    <View className="px-4">
      <Pressable
        accessibilityRole="button"
        accessibilityLabel={t('reports.period.change')}
        accessibilityHint={t('reports.period.current', {
          label: t(
            PRESETS.find((p) => p.key === range)?.labelKey ??
              'common.timeRange.customRange',
          ),
        })}
        onPress={() => setOpen(true)}
        className="min-h-11 flex-row items-center gap-3 rounded-2xl border border-border bg-card px-4 active:opacity-70"
      >
        <View className="flex-1">
          <Text className="font-sans-semibold text-base text-foreground">
            {t('reports.period.entries', { count: entryCount })}
          </Text>
          <Text
            numberOfLines={1}
            className="font-mono text-xs text-foreground-muted"
          >
            {bounds
              ? `(${bounds.from} – ${bounds.to})`
              : t('reports.period.allTime')}
          </Text>
        </View>

        <Ionicons
          name="calendar-outline"
          size={20}
          color={palette.foregroundMuted}
        />
      </Pressable>

      <Modal
        visible={open}
        transparent
        animationType="fade"
        onRequestClose={() => setOpen(false)}
      >
        <ThemeScope className="flex-1">
          <View className="flex-1 justify-end bg-black/50">
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('common.close')}
              onPress={() => setOpen(false)}
              className="absolute inset-0"
            />
            <View className="rounded-t-[20px] border-t border-border bg-card p-4">
              <Text className="pb-3 font-sans-semibold text-lg text-foreground">
                {t('reports.period.title')}
              </Text>

              <ScrollView className="max-h-72">
                {PRESETS.map((preset) => {
                  const active = preset.key === range;
                  return (
                    <Pressable
                      key={preset.key}
                      accessibilityRole="radio"
                      accessibilityState={{ selected: active }}
                      onPress={() => {
                        onRange(preset.key);
                        setOpen(false);
                      }}
                      className="flex-row items-center justify-between rounded-2xl px-2 py-3 active:opacity-70"
                    >
                      <Text
                        className={
                          active
                            ? 'font-sans-semibold text-foreground'
                            : 'font-sans text-foreground-muted'
                        }
                      >
                        {t(preset.labelKey)}
                      </Text>
                      {active ? (
                        <Ionicons
                          name="checkmark"
                          size={18}
                          color={palette.brand}
                        />
                      ) : null}
                    </Pressable>
                  );
                })}
              </ScrollView>

              {range === 'custom' ? (
                <View className="mt-2 flex-row gap-2">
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

              <Pressable
                accessibilityRole="button"
                onPress={() => setOpen(false)}
                className="mt-3 items-center rounded-2xl bg-brand py-3 active:opacity-80"
              >
                <Text className="font-sans-semibold text-on-brand">
                  {t('common.done')}
                </Text>
              </Pressable>
            </View>
          </View>
        </ThemeScope>
      </Modal>
    </View>
  );
}
