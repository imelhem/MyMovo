import { inputSurface } from '@/lib/input-surface';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useMemo, useState } from 'react';
import { Modal, Pressable, Text, View } from 'react-native';

import { ThemeScope } from '@/components/theme-scope';
import { useAppTheme } from '@/context/settings';
import { getActiveLocaleTag } from '@/i18n/formatting';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { toISODate } from '@/utils/date';

type DateFieldProps = {
  label: string;
  value: string;
  onChange: (date: string) => void;
  error?: string;
  hint?: string;
};

/** Locale-aware month/weekday names via Intl; calendar math unchanged. */
function useCalendarNames(): { weekdays: string[]; months: string[] } {
  const { currentLanguage } = useAppTranslation();
  return useMemo(() => {
    const tag = getActiveLocaleTag();
    void currentLanguage;
    try {
      const months = Array.from({ length: 12 }, (_, m) =>
        new Intl.DateTimeFormat(tag, { month: 'long' }).format(
          new Date(2026, m, 1),
        ),
      );
      // 2026-09-13 is a Sunday — labels follow the Sunday-first grid.
      const sunday = new Date(2026, 8, 13).getTime();
      const weekdays = Array.from({ length: 7 }, (_, i) =>
        new Intl.DateTimeFormat(tag, { weekday: 'short' }).format(
          new Date(sunday + i * 24 * 60 * 60 * 1000),
        ),
      );
      return { weekdays, months };
    } catch {
      return {
        weekdays: ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'],
        months: [
          'January',
          'February',
          'March',
          'April',
          'May',
          'June',
          'July',
          'August',
          'September',
          'October',
          'November',
          'December',
        ],
      };
    }
  }, [currentLanguage]);
}

function parseISO(value: string): Date | null {
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(value.trim());
  if (!match) {
    return null;
  }
  const year = Number(match[1]);
  const month = Number(match[2]) - 1;
  const day = Number(match[3]);
  const date = new Date(year, month, day);
  if (
    date.getFullYear() !== year ||
    date.getMonth() !== month ||
    date.getDate() !== day
  ) {
    return null;
  }
  return date;
}

export function DateField({
  label,
  value,
  onChange,
  error,
  hint,
}: DateFieldProps) {
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
  const { weekdays: WEEKDAYS, months: MONTHS } = useCalendarNames();
  const [open, setOpen] = useState(false);
  const selected = parseISO(value);
  const today = useMemo(() => new Date(), []);
  const [viewYear, setViewYear] = useState(
    selected ? selected.getFullYear() : today.getFullYear(),
  );
  const [viewMonth, setViewMonth] = useState(
    selected ? selected.getMonth() : today.getMonth(),
  );

  function openPicker() {
    setViewYear(selected ? selected.getFullYear() : today.getFullYear());
    setViewMonth(selected ? selected.getMonth() : today.getMonth());
    setOpen(true);
  }

  function go(offset: number) {
    const next = new Date(viewYear, viewMonth + offset, 1);
    setViewYear(next.getFullYear());
    setViewMonth(next.getMonth());
  }

  const cells: (number | null)[] = useMemo(() => {
    const first = new Date(viewYear, viewMonth, 1);
    const daysInMonth = new Date(viewYear, viewMonth + 1, 0).getDate();
    const lead = first.getDay();
    const out: (number | null)[] = [];
    for (let i = 0; i < lead; i++) {
      out.push(null);
    }
    for (let d = 1; d <= daysInMonth; d++) {
      out.push(d);
    }
    return out;
  }, [viewYear, viewMonth]);

  function handleSelect(day: number) {
    onChange(toISODate(new Date(viewYear, viewMonth, day)));
    setOpen(false);
  }

  const todayISO = toISODate(today);

  return (
    <View className="gap-1.5">
      <Text className="font-sans-medium text-sm text-foreground">{label}</Text>
      <Pressable
        accessibilityRole="button"
        onPress={openPicker}
        className={`flex-row items-center justify-between rounded-2xl border px-4 py-3 ${inputSurface(error)}`}
      >
        <Text
          className={
            value.trim() === ''
              ? 'font-mono text-base text-foreground-muted'
              : 'font-mono text-base text-foreground'
          }
        >
          {value.trim() === '' ? t('common.dateTime.selectDate') : value}
        </Text>
        <Ionicons
          name="calendar-outline"
          size={20}
          color={palette.foregroundMuted}
        />
      </Pressable>
      {error ? (
        <Text className="font-sans text-xs text-danger">{error}</Text>
      ) : null}
      {hint ? (
        <Text className="font-sans text-xs text-foreground-muted">{hint}</Text>
      ) : null}

      <Modal
        visible={open}
        transparent
        animationType="fade"
        onRequestClose={() => setOpen(false)}
      >
        <ThemeScope className="flex-1">
          <View className="flex-1 items-center justify-center bg-black/60 px-6">
            <View className="w-full rounded-[20px] border border-border bg-card p-4">
              <View className="flex-row items-center justify-between pb-3">
                <Text className="font-sans-bold text-lg text-foreground">
                  {MONTHS[viewMonth]} {viewYear}
                </Text>
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={t('common.close')}
                  onPress={() => setOpen(false)}
                  className="h-9 w-9 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
                >
                  <Ionicons name="close" size={20} color={palette.foreground} />
                </Pressable>
              </View>
              <View className="mb-1 flex-row">
                {WEEKDAYS.map((w) => (
                  <Text
                    key={w}
                    className="w-[14.285%] text-center font-sans-medium text-xs text-foreground-muted"
                  >
                    {w}
                  </Text>
                ))}
              </View>
              <View className="flex-row flex-wrap">
                {cells.map((day, i) => {
                  if (day == null) {
                    return <View key={`blank-${i}`} className="w-[14.285%]" />;
                  }
                  const dateStr = toISODate(new Date(viewYear, viewMonth, day));
                  const isSelected = selected != null && dateStr === value;
                  const isToday = dateStr === todayISO;
                  return (
                    <Pressable
                      key={dateStr}
                      accessibilityRole="button"
                      onPress={() => handleSelect(day)}
                      className={`my-0.5 h-10 w-[14.285%] items-center justify-center rounded-full ${
                        isSelected ? 'bg-brand' : ''
                      }`}
                    >
                      <Text
                        className={`font-sans text-base ${
                          isSelected
                            ? 'font-sans-semibold text-on-brand'
                            : 'text-foreground'
                        }`}
                      >
                        {day}
                      </Text>
                      {isToday && !isSelected ? (
                        <View className="absolute bottom-1 h-1 w-1 rounded-full bg-brand" />
                      ) : null}
                    </Pressable>
                  );
                })}
              </View>
              <View className="mt-3 flex-row gap-2">
                <Pressable
                  accessibilityRole="button"
                  onPress={() => go(-1)}
                  className="flex-1 flex-row items-center justify-center gap-1 rounded-xl border border-border bg-background-elevated py-3 active:opacity-80"
                >
                  <Ionicons
                    name={isRTL ? 'chevron-forward' : 'chevron-back'}
                    size={18}
                    color={palette.brand}
                  />
                  <Text className="font-sans-medium text-sm text-foreground">
                    {t('common.dateTime.prev')}
                  </Text>
                </Pressable>
                <Pressable
                  accessibilityRole="button"
                  onPress={() => go(1)}
                  className="flex-1 flex-row items-center justify-center gap-1 rounded-xl border border-border bg-background-elevated py-3 active:opacity-80"
                >
                  <Text className="font-sans-medium text-sm text-foreground">
                    {t('common.dateTime.next')}
                  </Text>
                  <Ionicons
                    name={isRTL ? 'chevron-back' : 'chevron-forward'}
                    size={18}
                    color={palette.brand}
                  />
                </Pressable>
              </View>
            </View>
          </View>
        </ThemeScope>
      </Modal>
    </View>
  );
}
