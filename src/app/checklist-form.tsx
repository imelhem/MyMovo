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

import { DateField } from '@/components/date-field';
import { FormField } from '@/components/form-field';
import { TimeField } from '@/components/time-field';
import { useAppTheme } from '@/context/settings';
import {
  createChecklistRun,
  getChecklistTemplateItems,
  getChecklistTemplates,
  type ChecklistTemplate,
} from '@/db/checklists';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import {
  displayName,
  getPrimaryVehicle,
  getVehicles,
  type Vehicle,
} from '@/db/vehicles';
import { isValidISODate, isValidTime, nowTime, todayISO } from '@/utils/date';

type FieldErrors = {
  date?: string;
  time?: string;
  template?: string;
};

export default function ChecklistFormScreen() {
  const { palette } = useAppTheme();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{ vehicleId?: string; templateId?: string }>();

  const [vehicleLabel, setVehicleLabel] = useState('');
  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const [templates, setTemplates] = useState<ChecklistTemplate[]>([]);
  const [templateId, setTemplateId] = useState<number | null>(
    params.templateId ? Number(params.templateId) : null,
  );
  const [checks, setChecks] = useState<{ label: string; checked: boolean }[]>([]);
  const [date, setDate] = useState(todayISO());
  const [time, setTime] = useState(nowTime());
  const [notes, setNotes] = useState('');
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);

  async function applyVehicle(vehicle: Vehicle | null) {
    if (!vehicle) {
      return;
    }
    setVehicleId(vehicle.id);
    setVehicleLabel(displayName(vehicle));
  }

  useEffect(() => {
    let active = true;
    async function load() {
      const list = await getVehicles(db);
      if (!active) return;
      let vehicle =
        params.vehicleId != null
          ? list.find((v) => v.id === Number(params.vehicleId)) ?? null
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

      const tpl = await getChecklistTemplates(db);
      if (!active) return;
      setTemplates(tpl);
      const initialId = params.templateId ? Number(params.templateId) : null;
      const resolvedId =
        initialId != null && tpl.some((t) => t.id === initialId)
          ? initialId
          : (tpl[0]?.id ?? null);
      setTemplateId(resolvedId);
      if (resolvedId != null) {
        const items = await getChecklistTemplateItems(db, resolvedId);
        if (!active) return;
        setChecks(items.map((i) => ({ label: i.label, checked: false })));
      }
    }
    load();
    return () => {
      active = false;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [db]);

  async function handleSelectTemplate(id: number) {
    setTemplateId(id);
    const items = await getChecklistTemplateItems(db, id);
    setChecks(items.map((i) => ({ label: i.label, checked: false })));
  }

  function toggleCheck(index: number) {
    setChecks((prev) =>
      prev.map((item, i) =>
        i === index ? { ...item, checked: !item.checked } : item,
      ),
    );
  }

  const doneCount = checks.filter((c) => c.checked).length;

  async function handleSave() {
    if (vehicleId == null) {
      Alert.alert('No vehicle', 'Create a vehicle in the Garage first.');
      return;
    }

    const next: FieldErrors = {};
    if (!isValidISODate(date)) {
      next.date = 'Use the format YYYY-MM-DD.';
    }
    if (time.trim() !== '' && !isValidTime(time)) {
      next.time = 'Use the format HH:MM.';
    }
    if (templateId == null) {
      next.template = 'Select a checklist.';
    }

    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    setSaving(true);
    try {
      await createChecklistRun(db, {
        vehicleId,
        templateId,
        date: date.trim(),
        time: time.trim() === '' ? null : time.trim(),
        notes: notes.trim() === '' ? null : notes.trim(),
        items: checks,
      });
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
          New Checklist
        </Text>
        <Pressable
          accessibilityRole="button"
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
            <Text className="flex-1 font-sans-medium text-base text-foreground" numberOfLines={1}>
              {vehicleLabel || 'Vehicle'}
            </Text>
          </View>

          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              Checklist
            </Text>
            <View className="flex-row flex-wrap gap-2">
              {templates.map((tpl) => {
                const active = tpl.id === templateId;
                return (
                  <Pressable
                    key={tpl.id}
                    accessibilityRole="radio"
                    accessibilityState={{ selected: active }}
                    onPress={() => void handleSelectTemplate(tpl.id)}
                    className={`rounded-full border px-3 py-1.5 ${
                      active ? 'border-brand bg-brand' : 'border-border bg-card'
                    }`}
                  >
                    <Text
                      className={`text-sm ${
                        active
                          ? 'font-sans-semibold text-on-brand'
                          : 'font-sans text-foreground'
                      }`}
                    >
                      {tpl.name} ({tpl.itemCount})
                    </Text>
                  </Pressable>
                );
              })}
            </View>
            {errors.template ? (
              <Text className="font-sans text-xs text-danger">{errors.template}</Text>
            ) : null}
          </View>

          <View className="flex-row gap-3">
            <View className="flex-1">
              <DateField
                label="Date"
                value={date}
                onChange={setDate}
                error={errors.date}
              />
            </View>
            <View className="flex-1">
              <TimeField
                label="Time"
                value={time}
                onChange={setTime}
                error={errors.time}
              />
            </View>
          </View>

          {checks.length > 0 ? (
            <View className="gap-1.5">
              <Text className="font-sans-medium text-sm text-foreground">
                Items ({doneCount}/{checks.length})
              </Text>
              <View className="overflow-hidden rounded-2xl border border-border bg-card">
                {checks.map((item, index) => (
                  <Pressable
                    key={`${item.label}-${index}`}
                    accessibilityRole="checkbox"
                    accessibilityState={{ checked: item.checked }}
                    onPress={() => toggleCheck(index)}
                    className={`flex-row items-center gap-3 px-4 py-3 active:bg-background-elevated ${
                      index > 0 ? 'border-t border-border' : ''
                    }`}
                  >
                    <View
                      className={`h-6 w-6 items-center justify-center rounded-md border ${
                        item.checked ? 'border-brand bg-brand' : 'border-border'
                      }`}
                    >
                      {item.checked ? (
                        <Ionicons name="checkmark" size={16} color={palette.onBrand} />
                      ) : null}
                    </View>
                    <Text
                      className={`flex-1 text-base ${
                        item.checked
                          ? 'font-sans text-foreground-muted line-through'
                          : 'font-sans text-foreground'
                      }`}
                    >
                      {item.label}
                    </Text>
                  </Pressable>
                ))}
              </View>
            </View>
          ) : null}

          <FormField
            label="Notes"
            value={notes}
            onChangeText={setNotes}
            placeholder="Additional notes…"
            autoCapitalize="sentences"
            multiline
            numberOfLines={3}
            textAlignVertical="top"
          />

          <Pressable
            accessibilityRole="button"
            onPress={handleSave}
            disabled={saving}
            className="items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {saving ? 'Saving…' : `Save checklist (${doneCount}/${checks.length})`}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
