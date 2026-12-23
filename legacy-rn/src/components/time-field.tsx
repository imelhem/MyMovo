import { inputSurface } from '@/lib/input-surface';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useState } from 'react';
import { Modal, Pressable, Text, View } from 'react-native';

import { ThemeScope } from '@/components/theme-scope';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { isValidTime, nowTime } from '@/utils/date';

type TimeFieldProps = {
  label: string;
  value: string;
  onChange: (time: string) => void;
  error?: string;
  hint?: string;
};

function pad(n: number): string {
  return String(n).padStart(2, '0');
}

function parseTime(value: string): { hours: number; minutes: number } | null {
  const match = /^(\d{2}):(\d{2})$/.exec(value.trim());
  if (!match) {
    return null;
  }
  const hours = Number(match[1]);
  const minutes = Number(match[2]);
  if (hours < 0 || hours > 23 || minutes < 0 || minutes > 59) {
    return null;
  }
  return { hours, minutes };
}

function Stepper({
  label,
  value,
  min,
  max,
  onChange,
}: {
  label: string;
  value: number;
  min: number;
  max: number;
  onChange: (next: number) => void;
}) {
  const { t } = useAppTranslation();
  const { palette } = useAppTheme();
  return (
    <View className="flex-1 items-center gap-2">
      <Text className="font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
        {label}
      </Text>
      <Pressable
        accessibilityRole="button"
        accessibilityLabel={t('common.listSelect.increase', { label })}
        onPress={() => onChange(value >= max ? min : value + 1)}
        className="h-11 w-11 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
      >
        <Ionicons name="chevron-up" size={22} color={palette.amber} />
      </Pressable>
      <Text className="font-mono-bold text-4xl text-foreground">
        {pad(value)}
      </Text>
      <Pressable
        accessibilityRole="button"
        accessibilityLabel={t('common.listSelect.decrease', { label })}
        onPress={() => onChange(value <= min ? max : value - 1)}
        className="h-11 w-11 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
      >
        <Ionicons name="chevron-down" size={22} color={palette.amber} />
      </Pressable>
    </View>
  );
}

export function TimeField({
  label,
  value,
  onChange,
  error,
  hint,
}: TimeFieldProps) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const [open, setOpen] = useState(false);
  const [hours, setHours] = useState(12);
  const [minutes, setMinutes] = useState(0);

  function openPicker() {
    const parsed = parseTime(value) ??
      parseTime(nowTime()) ?? { hours: 12, minutes: 0 };
    setHours(parsed.hours);
    setMinutes(parsed.minutes);
    setOpen(true);
  }

  function handleDone() {
    onChange(`${pad(hours)}:${pad(minutes)}`);
    setOpen(false);
  }

  const valid = value.trim() === '' || isValidTime(value);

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
            value.trim() === '' || !valid
              ? 'font-mono text-base text-foreground-muted'
              : 'font-mono text-base text-foreground'
          }
        >
          {value.trim() === '' ? t('common.dateTime.selectTime') : value}
        </Text>
        <Ionicons
          name="time-outline"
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
                  {t('common.dateTime.pickTime')}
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
              <View className="flex-row items-start justify-center py-2">
                <Stepper
                  label={t('common.dateTime.hours')}
                  value={hours}
                  min={0}
                  max={23}
                  onChange={setHours}
                />
                <Text className="font-mono-bold text-4xl text-foreground-muted">
                  :
                </Text>
                <Stepper
                  label={t('common.dateTime.minutes')}
                  value={minutes}
                  min={0}
                  max={59}
                  onChange={setMinutes}
                />
              </View>
              <View className="mt-3 flex-row gap-2">
                <Pressable
                  accessibilityRole="button"
                  onPress={() => {
                    const parsed = parseTime(nowTime());
                    if (parsed) {
                      setHours(parsed.hours);
                      setMinutes(parsed.minutes);
                    }
                  }}
                  className="flex-1 items-center justify-center rounded-xl border border-border bg-background-elevated py-3 active:opacity-80"
                >
                  <Text className="font-sans-medium text-sm text-foreground">
                    {t('common.dateTime.now')}
                  </Text>
                </Pressable>
                <Pressable
                  accessibilityRole="button"
                  onPress={handleDone}
                  className="flex-[2] items-center justify-center rounded-xl bg-brand py-3 active:opacity-90"
                >
                  <Text className="font-sans-semibold text-sm text-on-brand">
                    {t('common.dateTime.done')}
                  </Text>
                </Pressable>
              </View>
            </View>
          </View>
        </ThemeScope>
      </Modal>
    </View>
  );
}
