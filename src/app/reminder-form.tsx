import Ionicons from '@expo/vector-icons/Ionicons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useState } from 'react';
import {
  Alert,
  KeyboardAvoidingView,
  Platform,
  Pressable,
  ScrollView,
  Text,
  View,
} from 'react-native';

import { FormField } from '@/components/form-field';
import { DateField } from '@/components/date-field';
import { ListSelectField } from '@/components/list-select-field';
import { TimeField } from '@/components/time-field';
import { useAppTheme } from '@/context/settings';
import {
  createReminder,
  getReminderById,
  updateReminder,
  type PeriodUnit,
  type ReminderInput,
  type ReminderKind,
} from '@/db/reminders';
import { getListItems, type ListItem } from '@/db/lists';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import type { OdometerUnit } from '@/db/settings';
import {
  displayName,
  getPrimaryVehicle,
  getVehicles,
  type Vehicle,
} from '@/db/vehicles';
import { isValidISODate, isValidTime, nowTime, todayISO } from '@/utils/date';
import {
  formatKm,
  odometerUnitSuffix,
  usageMeterLabel,
  usageMeterLabelWithUnit,
} from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type DueMode = 'odometer' | 'date';

type FieldErrors = {
  category?: string;
  date?: string;
  time?: string;
  dueOdometer?: string;
  interval?: string;
  repeatCount?: string;
};

const PERIOD_UNIT_KEYS: { key: PeriodUnit; labelKey: string; days: number }[] =
  [
    { key: 'day', labelKey: 'maintenance.reminderForm.days', days: 1 },
    { key: 'week', labelKey: 'maintenance.reminderForm.weeks', days: 7 },
    { key: 'month', labelKey: 'maintenance.reminderForm.months', days: 30 },
  ];

export default function ReminderFormScreen() {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{ id?: string; vehicleId?: string }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicleLabel, setVehicleLabel] = useState('');
  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const [vehicleOdometer, setVehicleOdometer] = useState(0);
  const [odometerUnit, setOdometerUnit] = useState<OdometerUnit | undefined>(
    undefined,
  );
  const [kind, setKind] = useState<ReminderKind>('maintenance');
  const [category, setCategory] = useState('');
  const [categoryItems, setCategoryItems] = useState<ListItem[]>([]);
  const [dueMode, setDueMode] = useState<DueMode>('odometer');
  const [dueDate, setDueDate] = useState(todayISO());
  const [dueTime, setDueTime] = useState(nowTime());
  const [dueOdometer, setDueOdometer] = useState('');
  const [recurring, setRecurring] = useState(false);
  const [interval, setInterval] = useState('');
  const [periodUnit, setPeriodUnit] = useState<PeriodUnit>('day');
  const [repeatCount, setRepeatCount] = useState('');
  const [notes, setNotes] = useState('');
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);

  async function applyVehicle(vehicle: Vehicle | null) {
    if (!vehicle) {
      return;
    }
    setVehicleId(vehicle.id);
    setVehicleLabel(displayName(vehicle));
    setVehicleOdometer(vehicle.odometer);
    setOdometerUnit(vehicle.odometerUnit);
  }

  useEffect(() => {
    let active = true;
    async function load() {
      const list = await getVehicles(db);
      if (!active) return;
      let vehicle =
        params.vehicleId != null
          ? (list.find((v) => v.id === Number(params.vehicleId)) ?? null)
          : null;
      if (!vehicle) {
        const lastId = await getLastVehicleId(db);
        vehicle =
          (lastId != null ? list.find((v) => v.id === lastId) : null) ??
          list[0] ??
          null;
      }
      if (!vehicle) {
        vehicle = await getPrimaryVehicle(db);
        if (!active) return;
      }
      if (!active) return;
      await applyVehicle(vehicle);
      if (vehicle) {
        void setLastVehicleId(db, vehicle.id);
      }

      if (editingId) {
        const reminder = await getReminderById(db, editingId);
        if (!active || !reminder) return;
        const recordVehicle =
          list.find((v) => v.id === reminder.vehicleId) ?? null;
        if (recordVehicle) {
          await applyVehicle(recordVehicle);
        }
        setKind(reminder.kind ?? 'maintenance');
        setCategory(reminder.category ?? '');
        if (reminder.dueOdometer != null) {
          setDueMode('odometer');
          setDueOdometer(String(reminder.dueOdometer));
        } else if (reminder.dueDate) {
          setDueMode('date');
          setDueDate(reminder.dueDate);
          setDueTime(reminder.time ?? '');
        }
        const isRecurring =
          reminder.frequencyType === 'days' || reminder.frequencyType === 'km';
        setRecurring(isRecurring);
        if (isRecurring) {
          if (reminder.frequencyType === 'km') {
            setInterval(
              reminder.frequencyValue != null
                ? String(reminder.frequencyValue)
                : '',
            );
          } else {
            setPeriodUnit(reminder.periodUnit ?? 'day');
            setInterval(
              reminder.periodValue != null
                ? String(reminder.periodValue)
                : reminder.frequencyValue != null
                  ? String(reminder.frequencyValue)
                  : '',
            );
          }
        }
        setRepeatCount(
          reminder.repeatCount != null && reminder.repeatCount > 0
            ? String(reminder.repeatCount)
            : '',
        );
        setNotes(reminder.description ?? '');
      }
    }
    load();
    return () => {
      active = false;
    };
  }, [db, editingId, params.vehicleId]);

  useEffect(() => {
    let active = true;
    getListItems(
      db,
      kind === 'expense' ? 'expense_category' : 'service_type',
    ).then((list) => {
      if (active) {
        setCategoryItems(list);
      }
    });
    return () => {
      active = false;
    };
  }, [db, kind]);

  function handleSelectKind(next: ReminderKind) {
    if (next !== kind) {
      setKind(next);
      setCategory('');
    }
  }

  const categoryValueId =
    categoryItems.find(
      (i) => i.name.toLowerCase() === category.trim().toLowerCase(),
    )?.id ?? null;

  const intervalValue = interval.trim() === '' ? null : Number(interval);
  const repeatValue = repeatCount.trim() === '' ? null : Number(repeatCount);
  const periodDays =
    PERIOD_UNIT_KEYS.find((u) => u.key === periodUnit)?.days ?? 1;

  async function handleSave(keepOpen = false) {
    if (vehicleId == null) {
      Alert.alert(
        t('maintenance.noVehicle'),
        t('maintenance.createVehicleFirst'),
      );
      return;
    }

    const next: FieldErrors = {};
    if (category.trim() === '') {
      next.category =
        kind === 'expense'
          ? t('maintenance.reminderForm.selectExpenseType')
          : t('maintenance.reminderForm.selectServiceType');
    }
    if (
      dueMode === 'date' &&
      dueDate.trim() !== '' &&
      !isValidISODate(dueDate.trim())
    ) {
      next.date = t('common.validation.invalidDate');
    }
    if (dueMode === 'date' && dueTime.trim() !== '' && !isValidTime(dueTime)) {
      next.time = t('common.validation.invalidTime');
    }
    if (dueMode === 'odometer' && dueOdometer.trim() !== '') {
      const odo = Number(dueOdometer);
      if (Number.isNaN(odo) || odo < 0) {
        next.dueOdometer = t('common.validation.invalidOdometer');
      }
    }
    if (recurring) {
      if (
        intervalValue == null ||
        Number.isNaN(intervalValue) ||
        intervalValue <= 0
      ) {
        next.interval = t('maintenance.reminderForm.intervalInvalid');
      }
      if (
        repeatValue != null &&
        (Number.isNaN(repeatValue) ||
          !Number.isInteger(repeatValue) ||
          repeatValue <= 0)
      ) {
        next.repeatCount = t('maintenance.reminderForm.repeatInvalid');
      }
    }

    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    const cleanCategory = category.trim();
    const title =
      cleanCategory !== ''
        ? cleanCategory
        : kind === 'expense'
          ? t('maintenance.reminderForm.expense')
          : t('maintenance.reminderForm.maintenance');
    const input: ReminderInput = {
      vehicleId,
      title,
      description: notes.trim() === '' ? null : notes.trim(),
      kind,
      category: cleanCategory === '' ? null : cleanCategory,
      frequencyType: recurring
        ? dueMode === 'date'
          ? 'days'
          : odometerUnit === 'hours'
            ? 'hours'
            : 'km'
        : null,
      frequencyValue:
        recurring && intervalValue != null
          ? dueMode === 'date'
            ? Math.round(intervalValue * periodDays)
            : intervalValue
          : null,
      periodUnit: recurring && dueMode === 'date' ? periodUnit : null,
      periodValue: recurring ? intervalValue : null,
      repeatCount:
        repeatValue != null && repeatValue > 0 ? Math.trunc(repeatValue) : null,
    };

    if (dueMode === 'date') {
      input.dueDate = dueDate.trim() === '' ? null : dueDate.trim();
      input.time = dueTime.trim() === '' ? null : dueTime.trim();
      input.dueOdometer = null;
    } else {
      input.dueOdometer =
        dueOdometer.trim() === '' ? null : Number(dueOdometer);
      input.dueDate = null;
      input.time = null;
    }

    setSaving(true);
    try {
      if (editingId) {
        await updateReminder(db, editingId, input);
      } else {
        await createReminder(db, input);
      }
      if (keepOpen) {
        // Stay on the form with a clean slate for the next reminder.
        setCategory('');
        setDueDate(todayISO());
        setDueTime(nowTime());
        setDueOdometer('');
        setInterval('');
        setRepeatCount('');
        setNotes('');
        setErrors({});
        return;
      }
      router.back();
    } finally {
      setSaving(false);
    }
  }

  return (
    <KeyboardAvoidingView
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      className="flex-1 bg-background"
    >
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-xl text-foreground">
          {editingId
            ? t('maintenance.reminderForm.edit')
            : t('maintenance.reminderForm.new')}
        </Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.close')}
          onPress={() => router.back()}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
        >
          <Ionicons name="close" size={22} color={palette.foreground} />
        </Pressable>
      </View>
      <ScrollView
        keyboardShouldPersistTaps="handled"
        contentContainerStyle={{ paddingBottom: 32 }}
      >
        <View className="gap-4 p-4">
          <View className="flex-row items-center gap-2 rounded-2xl border border-border bg-card px-4 py-3">
            <Ionicons name="car-sport" size={18} color={palette.brand} />
            <Text
              className="flex-1 font-sans-medium text-base text-foreground"
              numberOfLines={1}
            >
              {vehicleLabel || t('maintenance.reminderForm.vehicle')}
            </Text>
          </View>

          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {t('maintenance.reminderForm.reminderType')}
            </Text>
            <View className="flex-row gap-1 rounded-xl bg-background-elevated p-1">
              {(
                [
                  {
                    key: 'maintenance',
                    labelKey: 'maintenance.reminderForm.maintenance',
                  },
                  {
                    key: 'expense',
                    labelKey: 'maintenance.reminderForm.expense',
                  },
                ] as { key: ReminderKind; labelKey: string }[]
              ).map((option) => {
                const active = option.key === kind;
                return (
                  <Pressable
                    key={option.key}
                    accessibilityRole="tab"
                    accessibilityState={{ selected: active }}
                    onPress={() => handleSelectKind(option.key)}
                    className={`flex-1 rounded-lg py-2 ${active ? 'bg-brand' : ''}`}
                  >
                    <Text
                      className={`text-center text-sm ${
                        active
                          ? 'font-sans-semibold text-on-brand'
                          : 'font-sans text-foreground-muted'
                      }`}
                    >
                      {t(option.labelKey)}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </View>

          <ListSelectField
            label={
              kind === 'expense'
                ? t('maintenance.reminderForm.expenseType')
                : t('maintenance.reminderForm.serviceType')
            }
            listCategory={
              kind === 'expense' ? 'expense_category' : 'service_type'
            }
            valueId={categoryValueId}
            onChange={(id) =>
              setCategory(categoryItems.find((i) => i.id === id)?.name ?? '')
            }
            placeholder={t('maintenance.reminderForm.selectType')}
            error={errors.category}
          />

          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {t('maintenance.reminderForm.remindMeBy')}
            </Text>
            <View className="flex-row gap-1 rounded-xl bg-background-elevated p-1">
              {(
                [
                  {
                    key: 'odometer',
                    label: `${usageMeterLabel(odometerUnit)} (${odometerUnitSuffix(odometerUnit)})`,
                  },
                  { key: 'date', label: t('maintenance.reminderForm.byDate') },
                ] as { key: DueMode; label: string }[]
              ).map((mode) => {
                const active = mode.key === dueMode;
                return (
                  <Pressable
                    key={mode.key}
                    accessibilityRole="tab"
                    accessibilityState={{ selected: active }}
                    onPress={() => setDueMode(mode.key)}
                    className={`flex-1 rounded-lg py-2 ${active ? 'bg-brand' : ''}`}
                  >
                    <Text
                      className={`text-center text-sm ${
                        active
                          ? 'font-sans-semibold text-on-brand'
                          : 'font-sans text-foreground-muted'
                      }`}
                    >
                      {mode.label}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </View>

          {dueMode === 'date' ? (
            <View className="flex-row gap-3">
              <View className="flex-1">
                <DateField
                  label={t('common.dateTime.dueDate')}
                  value={dueDate}
                  onChange={setDueDate}
                  error={errors.date}
                />
              </View>
              <View className="flex-1">
                <TimeField
                  label={t('common.dateTime.time')}
                  value={dueTime}
                  onChange={setDueTime}
                  error={errors.time}
                />
              </View>
            </View>
          ) : (
            <FormField
              label={usageMeterLabelWithUnit(odometerUnit)}
              value={dueOdometer}
              onChangeText={setDueOdometer}
              placeholder={t('maintenance.reminderForm.dueOdometerPlaceholder')}
              keyboardType="number-pad"
              error={errors.dueOdometer}
              hint={t('maintenance.reminderForm.current', {
                value: formatKm(vehicleOdometer, odometerUnit),
              })}
              mono
            />
          )}

          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {t('maintenance.reminderForm.frequency')}
            </Text>
            <View className="flex-row gap-1 rounded-xl bg-background-elevated p-1">
              {(
                [
                  { key: false, labelKey: 'maintenance.reminderForm.oneTime' },
                  { key: true, labelKey: 'maintenance.reminderForm.recurring' },
                ] as { key: boolean; labelKey: string }[]
              ).map((option) => {
                const active = option.key === recurring;
                return (
                  <Pressable
                    key={option.labelKey}
                    accessibilityRole="tab"
                    accessibilityState={{ selected: active }}
                    onPress={() => setRecurring(option.key)}
                    className={`flex-1 rounded-lg py-2 ${active ? 'bg-brand' : ''}`}
                  >
                    <Text
                      className={`text-center text-sm ${
                        active
                          ? 'font-sans-semibold text-on-brand'
                          : 'font-sans text-foreground-muted'
                      }`}
                    >
                      {t(option.labelKey)}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </View>

          {recurring ? (
            <>
              {dueMode === 'date' ? (
                <View className="flex-row gap-3">
                  <View className="flex-1">
                    <FormField
                      label={t('maintenance.reminderForm.every')}
                      value={interval}
                      onChangeText={setInterval}
                      placeholder={t(
                        'maintenance.reminderForm.everyPlaceholder',
                      )}
                      keyboardType="number-pad"
                      error={errors.interval}
                      mono
                    />
                  </View>
                  <View className="flex-1 gap-1.5">
                    <Text className="font-sans-medium text-sm text-foreground">
                      {t('maintenance.reminderForm.period')}
                    </Text>
                    <View className="flex-row gap-1 rounded-2xl border border-border bg-card p-1">
                      {PERIOD_UNIT_KEYS.map((unit) => {
                        const active = unit.key === periodUnit;
                        return (
                          <Pressable
                            key={unit.key}
                            accessibilityRole="radio"
                            accessibilityState={{ selected: active }}
                            onPress={() => setPeriodUnit(unit.key)}
                            className={`flex-1 items-center rounded-xl py-2.5 ${
                              active ? 'bg-brand' : ''
                            }`}
                          >
                            <Text
                              className={`text-xs ${
                                active
                                  ? 'font-sans-semibold text-on-brand'
                                  : 'font-sans text-foreground-muted'
                              }`}
                            >
                              {t(unit.labelKey)}
                            </Text>
                          </Pressable>
                        );
                      })}
                    </View>
                  </View>
                </View>
              ) : (
                <FormField
                  label={t('maintenance.reminderForm.repeatEvery', {
                    unit: odometerUnitSuffix(odometerUnit),
                  })}
                  value={interval}
                  onChangeText={setInterval}
                  placeholder={t(
                    'maintenance.reminderForm.repeatEveryPlaceholder',
                  )}
                  keyboardType="number-pad"
                  error={errors.interval}
                  mono
                />
              )}
              <FormField
                label={t('maintenance.reminderForm.repeatTimes')}
                value={repeatCount}
                onChangeText={setRepeatCount}
                placeholder={t(
                  'maintenance.reminderForm.repeatTimesPlaceholder',
                )}
                keyboardType="number-pad"
                error={errors.repeatCount}
                mono
              />
            </>
          ) : null}

          <FormField
            label={t('maintenance.reminderForm.notes')}
            value={notes}
            onChangeText={setNotes}
            placeholder={t('maintenance.form.notesPlaceholder')}
            autoCapitalize="sentences"
            multiline
            numberOfLines={3}
            textAlignVertical="top"
          />

          <View className="rounded-2xl border border-border bg-card p-3">
            <Text className="font-sans text-xs text-foreground-muted">
              {kind === 'expense'
                ? recurring
                  ? t('maintenance.reminderForm.doneHintExpenseRecurring')
                  : t('maintenance.reminderForm.doneHintExpense')
                : recurring
                  ? t('maintenance.reminderForm.doneHintServiceRecurring')
                  : t('maintenance.reminderForm.doneHintService')}
            </Text>
          </View>

          <View className="flex-row gap-2">
            <Pressable
              accessibilityRole="button"
              onPress={() => void handleSave()}
              disabled={saving}
              className="flex-1 items-center rounded-2xl bg-brand py-4 active:opacity-90"
            >
              <Text className="font-sans-semibold text-base text-on-brand">
                {saving
                  ? t('maintenance.reminderForm.saving')
                  : editingId
                    ? t('maintenance.reminderForm.saveChanges')
                    : t('maintenance.reminderForm.create')}
              </Text>
            </Pressable>
            {/* Lets several reminders (or the service/expense records behind
                them) be entered in one session instead of reopening the form. */}
            {editingId == null ? (
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t(
                  'maintenance.reminderForm.saveAndAddAnother',
                )}
                onPress={() => void handleSave(true)}
                disabled={saving}
                className="w-16 items-center justify-center rounded-2xl border border-border bg-background-elevated active:opacity-80"
              >
                <Ionicons name="add" size={22} color={palette.foreground} />
              </Pressable>
            ) : null}
          </View>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
