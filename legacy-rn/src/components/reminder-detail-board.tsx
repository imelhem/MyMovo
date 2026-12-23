import Ionicons from '@expo/vector-icons/Ionicons';
import { Text, View } from 'react-native';
import type { ReactNode } from 'react';
import type { AttentionItem } from '@/db/attention';
import { displayName, type Vehicle } from '@/db/vehicles';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { formatDateForDisplay, formatKm } from '@/utils/format';

function Section({ title, children }: { title: string; children: ReactNode }) {
  return (
    <View className="gap-4 rounded-3xl border border-border bg-card p-5">
      <Text className="font-sans-semibold text-xs uppercase tracking-wider text-foreground-muted">
        {title}
      </Text>
      {children}
    </View>
  );
}
function Field({ label, value }: { label: string; value: string }) {
  return (
    <View className="flex-1 gap-2 rounded-2xl bg-background-elevated p-3">
      <Text className="font-sans text-xs text-foreground-muted">{label}</Text>
      <Text className="font-sans-semibold text-base text-foreground">
        {value}
      </Text>
    </View>
  );
}
export function ReminderDetailBoard({
  item,
  vehicle,
}: {
  item: AttentionItem;
  vehicle?: Vehicle;
}) {
  const { t } = useAppTranslation();
  const { palette } = useAppTheme();
  const reminder = item.reminder;
  const repeating = Boolean(
    item.schedule ||
    (reminder?.frequencyType &&
      reminder.frequencyType !== 'none' &&
      (reminder.frequencyValue ?? 0) > 0),
  );
  const color =
    item.status === 'overdue'
      ? palette.danger
      : item.status === 'soon'
        ? palette.amber
        : palette.brand;
  const intervals: string[] = [];
  if (item.schedule?.distanceInterval != null)
    intervals.push(
      t('maintenance.unified.everyDistance', {
        value: formatKm(item.schedule.distanceInterval, vehicle?.odometerUnit),
      }),
    );
  if (item.schedule?.timeIntervalDays != null)
    intervals.push(
      t('maintenance.unified.everyDays', {
        count: item.schedule.timeIntervalDays,
      }),
    );
  if (!item.schedule && repeating && reminder?.frequencyValue) {
    if (reminder.frequencyType === 'days')
      intervals.push(
        t('maintenance.unified.everyDays', { count: reminder.frequencyValue }),
      );
    else
      intervals.push(
        t('maintenance.unified.everyDistance', {
          value: formatKm(
            reminder.frequencyValue,
            reminder.frequencyType === 'hours'
              ? 'hours'
              : vehicle?.odometerUnit,
          ),
        }),
      );
  }
  const notes = item.schedule?.notes ?? reminder?.description;
  const last =
    item.schedule?.lastServiceDate ?? reminder?.lastCompletedAt?.slice(0, 10);
  return (
    <View className="gap-4">
      <Section title={t('maintenance.detailBoard.overview')}>
        <View className="flex-row items-center gap-3">
          <View
            style={{ backgroundColor: `${color}1F` }}
            className="h-12 w-12 items-center justify-center rounded-2xl"
          >
            <Ionicons
              name={repeating ? 'repeat' : 'notifications-outline'}
              size={26}
              color={color}
            />
          </View>
          <View className="flex-1 gap-1">
            <Text className="font-sans-bold text-xl text-foreground">
              {item.title}
            </Text>
            <Text className="font-sans text-sm text-foreground-muted">
              {vehicle ? displayName(vehicle) : '—'}
            </Text>
          </View>
        </View>
        <View className="flex-row flex-wrap gap-2">
          <View
            style={{ backgroundColor: `${color}1F` }}
            className="rounded-full px-3 py-2"
          >
            <Text style={{ color }} className="font-sans-semibold text-xs">
              {t(`maintenance.unified.${item.status}`)}
            </Text>
          </View>
          <View className="rounded-full bg-background-elevated px-3 py-2">
            <Text className="font-sans-semibold text-xs text-foreground-muted">
              {t(
                repeating
                  ? 'maintenance.unified.repeating'
                  : 'maintenance.unified.oneTime',
              )}
            </Text>
          </View>
        </View>
      </Section>
      <Section title={t('maintenance.detailBoard.due')}>
        <View className="flex-row gap-3">
          <Field
            label={t('maintenance.activity.dueDate')}
            value={
              item.dueDate
                ? `${formatDateForDisplay(item.dueDate)}${reminder?.time ? ` · ${reminder.time}` : ''}`
                : '—'
            }
          />
          <Field
            label={t('maintenance.detailBoard.dueMeter')}
            value={
              item.dueOdometer == null
                ? '—'
                : formatKm(item.dueOdometer, vehicle?.odometerUnit)
            }
          />
        </View>
        {item.dueDate && item.dueOdometer != null && (
          <Text className="font-sans text-xs text-brand">
            {t('maintenance.unified.whicheverFirst')}
          </Text>
        )}
      </Section>
      <Section title={t('maintenance.detailBoard.repeat')}>
        {intervals.length ? (
          intervals.map((interval) => (
            <Text
              key={interval}
              className="font-sans-semibold text-base text-foreground"
            >
              {interval}
            </Text>
          ))
        ) : (
          <Text className="font-sans text-base text-foreground">
            {t('maintenance.unified.oneTime')}
          </Text>
        )}
        {item.schedule && intervals.length > 1 && (
          <Text className="font-sans text-xs text-brand">
            {t('maintenance.unified.whicheverFirst')}
          </Text>
        )}
        {last && (
          <Field
            label={t('maintenance.detailBoard.lastCompleted')}
            value={formatDateForDisplay(last)}
          />
        )}
        {reminder?.repeatCount != null && reminder.repeatCount > 0 && (
          <Field
            label={t('maintenance.detailBoard.completions')}
            value={`${reminder.completedCount} / ${reminder.repeatCount}`}
          />
        )}
      </Section>
      <Section title={t('maintenance.logView.notes')}>
        <Text className="font-sans text-base text-foreground-muted">
          {notes?.trim() || t('maintenance.detailBoard.noNotes')}
        </Text>
      </Section>
    </View>
  );
}
