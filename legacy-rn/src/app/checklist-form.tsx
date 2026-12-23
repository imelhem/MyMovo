import { useInactiveVehicleGuard } from '@/hooks/useInactiveVehicleGuard';
import { useLogValidation } from '@/hooks/useLogValidation';
import { AttachmentField } from '@/components/attachment-field';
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
import { getPrimaryVehicle, getVehicles, type Vehicle } from '@/db/vehicles';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import { isValidISODate, isValidTime, nowTime, todayISO } from '@/utils/date';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type FieldErrors = {
  date?: string;
  time?: string;
  template?: string;
};

export default function ChecklistFormScreen() {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const { validateLog, validationDialog } = useLogValidation();
  const router = useRouter();
  const params = useLocalSearchParams<{
    vehicleId?: string;
    templateId?: string;
  }>();

  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const { ensureVehicleActive, inactiveVehicleDialog } =
    useInactiveVehicleGuard(vehicleId, true);
  const [templates, setTemplates] = useState<ChecklistTemplate[]>([]);
  const [templateId, setTemplateId] = useState<number | null>(
    params.templateId ? Number(params.templateId) : null,
  );
  const [checks, setChecks] = useState<{ label: string; checked: boolean }[]>(
    [],
  );
  const [date, setDate] = useState(todayISO());
  const [time, setTime] = useState(nowTime());
  const [notes, setNotes] = useState('');
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);
  const [attachmentBusy, setAttachmentBusy] = useState(false);
  const [attachments, setAttachments] = useState<string[]>([]);
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);

  async function applyVehicle(vehicle: Vehicle | null) {
    if (!vehicle) {
      return;
    }
    setVehicleId(vehicle.id);
  }

  useEffect(() => {
    let active = true;
    async function load() {
      const list = await getVehicles(db);
      if (!active) return;
      setVehicles(list);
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
  }, [db, params.vehicleId, params.templateId]);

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
    if (saving || attachmentBusy) return;
    if (vehicleId == null) {
      Alert.alert(
        t('maintenance.noVehicle'),
        t('maintenance.createVehicleFirst'),
      );
      return;
    }
    if (!(await ensureVehicleActive())) return;

    const next: FieldErrors = {};
    if (!isValidISODate(date)) {
      next.date = t('common.validation.invalidDate');
    }
    if (time.trim() !== '' && !isValidTime(time)) {
      next.time = t('common.validation.invalidTime');
    }
    if (templateId == null) {
      next.template = t('maintenance.checklistForm.selectChecklist');
    }

    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    if (
      !(await validateLog({
        kind: 'checklist',
        vehicleId,
        date,
        time,
        category: String(templateId),
      }))
    )
      return;

    setSaving(true);
    try {
      await createChecklistRun(db, {
        vehicleId,
        templateId,
        date: date.trim(),
        time: time.trim() === '' ? null : time.trim(),
        attachments: attachments.length ? JSON.stringify(attachments) : null,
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
      {inactiveVehicleDialog}
      {validationDialog}
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-xl text-foreground">
          {t('maintenance.checklistForm.new')}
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
          <VehicleDropdown
            vehicles={vehicles}
            selectedId={vehicleId}
            onSelect={(id, returnedVehicle) => {
              if (returnedVehicle)
                setVehicles((current) => [
                  ...current.filter((vehicle) => vehicle.id !== id),
                  returnedVehicle,
                ]);
              const selectedVehicle =
                returnedVehicle ?? vehicles.find((v) => v.id === id);
              if (!selectedVehicle || (id === vehicleId && !returnedVehicle))
                return;
              setErrors({});
              void applyVehicle(selectedVehicle);
              void setLastVehicleId(db, id);
            }}
          />

          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {t('maintenance.checklistForm.checklist')}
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
              <Text className="font-sans text-xs text-danger">
                {errors.template}
              </Text>
            ) : null}
          </View>

          <View className="flex-row gap-3">
            <View className="flex-1">
              <DateField
                label={t('common.dateTime.date')}
                value={date}
                onChange={setDate}
                error={errors.date}
              />
            </View>
            <View className="flex-1">
              <TimeField
                label={t('common.dateTime.time')}
                value={time}
                onChange={setTime}
                error={errors.time}
              />
            </View>
          </View>

          {checks.length > 0 ? (
            <View className="gap-1.5">
              <Text className="font-sans-medium text-sm text-foreground">
                {t('maintenance.checklistForm.items', {
                  done: doneCount,
                  total: checks.length,
                })}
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
                        <Ionicons
                          name="checkmark"
                          size={16}
                          color={palette.onBrand}
                        />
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
            label={t('maintenance.checklistForm.notes')}
            value={notes}
            onChangeText={setNotes}
            placeholder={t('maintenance.form.notesPlaceholder')}
            autoCapitalize="sentences"
            multiline
            numberOfLines={3}
            textAlignVertical="top"
          />

          <AttachmentField
            value={attachments}
            onChange={setAttachments}
            onBusyChange={setAttachmentBusy}
          />
          <Pressable
            accessibilityRole="button"
            onPress={handleSave}
            disabled={saving || attachmentBusy}
            className="items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {saving
                ? t('common.saving')
                : t('maintenance.checklistForm.save', {
                    done: doneCount,
                    total: checks.length,
                  })}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
