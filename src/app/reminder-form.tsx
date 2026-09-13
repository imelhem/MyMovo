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
import { useAppTheme } from '@/context/settings';
import {
  createReminder,
  getReminderById,
  updateReminder,
  type ReminderInput,
} from '@/db/reminders';
import { getPrimaryVehicle } from '@/db/vehicles';
import type { OdometerUnit } from '@/db/settings';
import { isValidISODate } from '@/utils/date';
import { odometerUnitSuffix } from '@/utils/format';

type DueMode = 'date' | 'odometer';
type FrequencyMode = 'none' | 'days' | 'km';

type FieldErrors = {
  title?: string;
  date?: string;
};

export default function ReminderFormScreen() {
  const { palette } = useAppTheme();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{ id?: string }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const [odometerUnit, setOdometerUnit] = useState<OdometerUnit | undefined>(
    undefined,
  );
  const [title, setTitle] = useState('');
  const [description, setDescription] = useState('');
  const [dueMode, setDueMode] = useState<DueMode>('date');
  const [dueDate, setDueDate] = useState('');
  const [dueOdometer, setDueOdometer] = useState('');
  const [frequencyMode, setFrequencyMode] = useState<FrequencyMode>('none');
  const [frequencyValue, setFrequencyValue] = useState('');
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    let active = true;
    async function load() {
      const vehicle = await getPrimaryVehicle(db);
      if (!active) return;
      setVehicleId(vehicle?.id ?? null);
      setOdometerUnit(vehicle?.odometerUnit);

      if (editingId) {
        const reminder = await getReminderById(db, editingId);
        if (!active || !reminder) return;
        setTitle(reminder.title);
        setDescription(reminder.description ?? '');
        if (reminder.dueDate) {
          setDueMode('date');
          setDueDate(reminder.dueDate);
        } else if (reminder.dueOdometer != null) {
          setDueMode('odometer');
          setDueOdometer(String(reminder.dueOdometer));
        }
        if (reminder.frequencyType === 'days' || reminder.frequencyType === 'km') {
          setFrequencyMode(reminder.frequencyType);
          setFrequencyValue(
            reminder.frequencyValue != null ? String(reminder.frequencyValue) : '',
          );
        }
      }
    }
    load();
    return () => {
      active = false;
    };
  }, [db, editingId]);

  async function handleSave() {
    if (vehicleId == null) {
      Alert.alert('No vehicle', 'Create a vehicle in the Garage first.');
      return;
    }

    const next: FieldErrors = {};
    if (title.trim() === '') {
      next.title = 'Title is required.';
    }
    if (
      dueMode === 'date' &&
      dueDate.trim() !== '' &&
      !isValidISODate(dueDate.trim())
    ) {
      next.date = 'Use the format YYYY-MM-DD.';
    }

    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    const freqValue =
      frequencyMode === 'none' || frequencyValue.trim() === ''
        ? null
        : Number(frequencyValue);

    const input: ReminderInput = {
      vehicleId,
      title: title.trim(),
      description: description.trim() === '' ? null : description.trim(),
      frequencyType: frequencyMode === 'none' ? null : frequencyMode,
      frequencyValue: freqValue && Number.isFinite(freqValue) ? freqValue : null,
    };

    if (dueMode === 'date') {
      input.dueDate = dueDate.trim() === '' ? null : dueDate.trim();
      input.dueOdometer = null;
    } else {
      input.dueOdometer =
        dueOdometer.trim() === '' ? null : Number(dueOdometer);
      input.dueDate = null;
    }

    setSaving(true);
    try {
      if (editingId) {
        await updateReminder(db, editingId, input);
      } else {
        await createReminder(db, input);
      }
      router.back();
    } finally {
      setSaving(false);
    }
  }

  return (
    <KeyboardAvoidingView
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      className="flex-1 bg-background">
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-xl text-foreground">
          {editingId ? 'Edit Reminder' : 'New Reminder'}
        </Text>
        <Pressable
          accessibilityRole="button"
          onPress={() => router.back()}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70">
          <Ionicons name="close" size={22} color={palette.foreground} />
        </Pressable>
      </View>
      <ScrollView
        keyboardShouldPersistTaps="handled"
        contentContainerStyle={{ paddingBottom: 32 }}>
        <View className="gap-4 p-4">
          <FormField
            label="Title"
            value={title}
            onChangeText={setTitle}
            placeholder="e.g. Change engine oil"
            autoCapitalize="sentences"
            error={errors.title}
          />
          <FormField
            label="Description (optional)"
            value={description}
            onChangeText={setDescription}
            placeholder="e.g. Use 5W-30 oil"
            autoCapitalize="sentences"
          />

          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              Remind me by
            </Text>
            <View className="flex-row gap-1 rounded-xl bg-background-elevated p-1">
              {[
                { key: 'date', label: 'Date' },
                { key: 'odometer', label: 'Odometer' },
              ].map((mode) => {
                const active = mode.key === dueMode;
                return (
                  <Pressable
                    key={mode.key}
                    accessibilityRole="tab"
                    accessibilityState={{ selected: active }}
                    onPress={() => setDueMode(mode.key as DueMode)}
                    className={`flex-1 rounded-lg py-2 ${
                      active ? 'bg-brand' : ''
                    }`}>
                    <Text
                      className={`text-center text-sm ${
                        active
                          ? 'font-sans-semibold text-on-brand'
                          : 'font-sans text-foreground-muted'
                      }`}>
                      {mode.label}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </View>

          {dueMode === 'date' ? (
            <DateField
              label="Due date"
              value={dueDate}
              onChange={setDueDate}
              error={errors.date}
            />
          ) : (
            <FormField
              label={`Due odometer (${odometerUnitSuffix(odometerUnit)})`}
              value={dueOdometer}
              onChangeText={setDueOdometer}
              placeholder="e.g. 50000"
              keyboardType="number-pad"
              mono
            />
          )}

          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">Repeat</Text>
            <View className="flex-row flex-wrap gap-2">
              {(
                [
                  { key: 'none', label: 'No repeat' },
                  { key: 'days', label: 'Every N days' },
                  { key: 'km', label: `Every N ${odometerUnitSuffix(odometerUnit)}` },
                ] as { key: FrequencyMode; label: string }[]
              ).map((option) => {
                const active = option.key === frequencyMode;
                return (
                  <Pressable
                    key={option.key}
                    accessibilityRole="radio"
                    accessibilityState={{ selected: active }}
                    onPress={() =>
                      setFrequencyMode((prev) =>
                        prev === option.key ? 'none' : option.key,
                      )
                    }
                    className={`rounded-full border px-3 py-1.5 ${
                      active
                        ? 'border-brand bg-brand'
                        : 'border-border bg-card'
                    }`}>
                    <Text
                      className={`text-sm ${
                        active
                          ? 'font-sans-semibold text-on-brand'
                          : 'font-sans text-foreground'
                      }`}>
                      {option.label}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </View>

          {frequencyMode !== 'none' ? (
            <FormField
              label={
                frequencyMode === 'days'
                  ? 'Repeat every (days)'
                  : `Repeat every (${odometerUnitSuffix(odometerUnit)})`
              }
              value={frequencyValue}
              onChangeText={setFrequencyValue}
              placeholder={
                frequencyMode === 'days' ? 'e.g. 30' : 'e.g. 5000'
              }
              keyboardType="number-pad"
              mono
            />
          ) : null}

          <View className="rounded-2xl border border-border bg-card p-3">
            <Text className="font-sans text-xs text-foreground-muted">
              Marking this reminder as done records it in Maintenance.
            </Text>
          </View>

          <Pressable
            accessibilityRole="button"
            onPress={handleSave}
            disabled={saving}
            className="items-center rounded-2xl bg-brand py-4 active:opacity-90">
            <Text className="font-sans-semibold text-base text-on-brand">
              {saving
                ? 'Saving…'
                : editingId
                  ? 'Save changes'
                  : 'Create reminder'}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
