import { useInactiveVehicleGuard } from '@/hooks/useInactiveVehicleGuard';
import { loadAttention, attentionLogRoute } from '@/db/attention';
import { useTaskDuplicateCheck } from '@/hooks/useTaskDuplicateCheck';
/**
 * Smart maintenance schedules — create / edit.
 *
 * ONE SCREEN, KEYED OFF `id`
 * --------------------------
 * `id` present => edit, absent => create, exactly like `maintenance-form` and
 * `insurance-form`. Editing loads the RECORD, which wins over the remembered
 * vehicle: editing must not silently move a schedule onto whichever car was
 * looked at last.
 *
 * THE TEMPLATE PICKER IS A PREFILL, NOT A CONSTRAINT
 * --------------------------------------------------
 * The 13 named service templates plus "Custom" fill name, category and
 * intervals, then the fields stay editable. A schedule is a recurring PLAN the
 * user owns; a template only saves them typing the manufacturer's intervals.
 * "Custom" starts blank rather than pre-filling intervals, because a schedule
 * with no trigger is rejected by the repository and the user must set one.
 *
 * AT LEAST ONE INTERVAL IS REQUIRED IN THE UI
 * -------------------------------------------
 * `createMaintenanceSchedule` / `updateMaintenanceSchedule` reject a schedule
 * with neither a distance nor a time interval (`no_trigger`) because it could
 * never come due. That is validated HERE, before the save, so the user gets a
 * field-level message instead of a silent failure.
 */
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
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import { useAppTheme } from '@/context/settings';
import { syncScheduleReminders } from '@/db/maintenanceScheduleNotifications';
import {
  SCHEDULE_TEMPLATES,
  type ScheduleTemplate,
} from '@/db/maintenanceScheduleEngine';
import {
  createMaintenanceSchedule,
  getMaintenanceScheduleById,
  updateMaintenanceSchedule,
  type MaintenanceScheduleInput,
} from '@/db/maintenanceSchedules';
import {
  getLastVehicleId,
  setLastVehicleId,
  type OdometerUnit,
} from '@/db/settings';
import { getPrimaryVehicle, getVehicles, type Vehicle } from '@/db/vehicles';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { isValidISODate } from '@/utils/date';
import { odometerUnitSuffix } from '@/utils/format';

type FieldErrors = {
  name?: string;
  distanceInterval?: string;
  timeIntervalDays?: string;
  lastServiceDate?: string;
  lastDistance?: string;
};

/**
 * Interval field parser. `undefined` means "typed something that is not a
 * positive number", `null` means "left empty" — the same three-way outcome the
 * insurance form uses for money, because "absent" and "invalid" are different
 * validation results and both have to be distinguishable.
 */
function parseInterval(raw: string): number | null | undefined {
  const text = raw.trim();
  if (text === '') {
    return null;
  }
  const value = Number(text);
  if (!Number.isFinite(value) || value <= 0) {
    return undefined;
  }
  return Math.round(value);
}

export default function MaintenanceScheduleFormScreen() {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const { checkDuplicate, duplicateDialog } = useTaskDuplicateCheck();
  const router = useRouter();
  const params = useLocalSearchParams<{
    id?: string;
    vehicleId?: string;
    template?: string;
  }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const { ensureVehicleActive, inactiveVehicleDialog } =
    useInactiveVehicleGuard(vehicleId, !editingId);
  const [unit, setUnit] = useState<OdometerUnit | undefined>(undefined);
  const [templateKey, setTemplateKey] = useState<string | null>(null);
  const [name, setName] = useState('');
  const [category, setCategory] = useState('');
  const [distanceInterval, setDistanceInterval] = useState('');
  const [timeIntervalDays, setTimeIntervalDays] = useState('');
  const [lastServiceDate, setLastServiceDate] = useState('');
  const [lastDistance, setLastDistance] = useState('');
  const [notes, setNotes] = useState('');
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);
  const [servicing, setServicing] = useState(false);

  useEffect(() => {
    let active = true;
    async function load() {
      const list = await getVehicles(db);
      if (!active) return;
      setVehicles(list);

      if (editingId) {
        const schedule = await getMaintenanceScheduleById(db, editingId);
        if (!active || !schedule) return;
        const owner = list.find((v) => v.id === schedule.vehicleId);
        setVehicleId(schedule.vehicleId);
        setUnit(owner?.odometerUnit);
        setName(schedule.name);
        setCategory(schedule.category);
        setDistanceInterval(
          schedule.distanceInterval != null
            ? String(schedule.distanceInterval)
            : '',
        );
        setTimeIntervalDays(
          schedule.timeIntervalDays != null
            ? String(schedule.timeIntervalDays)
            : '',
        );
        setLastServiceDate(schedule.lastServiceDate ?? '');
        setLastDistance(
          schedule.lastDistance != null ? String(schedule.lastDistance) : '',
        );
        setNotes(schedule.notes ?? '');
        return;
      }

      const requested =
        params.vehicleId != null
          ? (list.find((v) => v.id === Number(params.vehicleId)) ?? null)
          : null;
      const lastId = await getLastVehicleId(db);
      // The remembered vehicle is resolved before the chain: an inline
      // ternary as the middle operand of `??` trips TS2871 in TypeScript 6.
      const remembered =
        lastId != null ? (list.find((v) => v.id === lastId) ?? null) : null;
      const vehicle =
        requested ?? remembered ?? list[0] ?? (await getPrimaryVehicle(db));
      if (!active || !vehicle) return;
      setVehicleId(vehicle.id);
      setUnit(vehicle.odometerUnit);
      const template = SCHEDULE_TEMPLATES.find(
        (entry) => entry.key === params.template,
      );
      if (template) {
        setTemplateKey(template.key);
        setName(
          template.key === 'custom'
            ? t('maintenance.suggested.custom')
            : t(`schedules.templates.${template.key}`, {
                defaultValue: template.name,
              }),
        );
        setCategory(template.category);
        setDistanceInterval(
          template.distanceKm != null && vehicle.odometerUnit !== 'hours'
            ? String(
                vehicle.odometerUnit === 'mi'
                  ? Math.round(template.distanceKm * 0.621371)
                  : template.distanceKm,
              )
            : '',
        );
        setTimeIntervalDays(template.days == null ? '' : String(template.days));
      }
    }
    load();

    return () => {
      active = false;
    };
  }, [db, editingId, params.vehicleId, params.template, t]);

  function handleSelectVehicle(id: number, returnedVehicle?: Vehicle) {
    if (returnedVehicle)
      setVehicles((current) => [
        ...current.filter((vehicle) => vehicle.id !== id),
        returnedVehicle,
      ]);
    setVehicleId(id);
    const owner = returnedVehicle ?? vehicles.find((v) => v.id === id);
    if (owner) {
      // The interval is expressed in the vehicle's own unit, so switching cars
      // changes what the number means and the label must follow it.
      setUnit(owner.odometerUnit);
      void setLastVehicleId(db, id);
    }
  }

  /**
   * Picking a template fills name, category and intervals. Existing edits to
   * those fields are overwritten deliberately — that is what "pre-fills" means,
   * and the fields remain editable afterwards.
   *
   * "Custom" clears instead: a blank schedule that already carries the name the
   * user typed would not be custom in any useful sense.
   */
  function applyTemplate(template: ScheduleTemplate) {
    if (template.key === templateKey) {
      setTemplateKey(null);
      return;
    }
    setTemplateKey(template.key);
    setName(
      t(`schedules.templates.${template.key}`, { defaultValue: template.name }),
    );
    setCategory(template.category);
    setDistanceInterval(
      template.distanceKm != null ? String(template.distanceKm) : '',
    );
    setTimeIntervalDays(template.days != null ? String(template.days) : '');
  }

  async function handleSave() {
    if (vehicleId == null) {
      Alert.alert(
        t('maintenance.noVehicle'),
        t('maintenance.createVehicleFirst'),
      );
      return;
    }
    if (!(await ensureVehicleActive())) return;

    const nameText = name.trim();
    const next: FieldErrors = {};
    if (nameText === '') {
      next.name = t('common.validation.required');
    }

    const distanceValue = parseInterval(distanceInterval);
    if (distanceValue === undefined) {
      next.distanceInterval = t('common.validation.invalidNumber');
    }
    const timeValue = parseInterval(timeIntervalDays);
    if (timeValue === undefined) {
      next.timeIntervalDays = t('common.validation.invalidNumber');
    }
    // The repository rejects `no_trigger`, so the same rule is enforced here
    // with a message attached to the interval fields that could fix it.
    if (distanceValue == null && timeValue == null) {
      const message = t('schedules.form.noTrigger');
      if (distanceValue === undefined) {
        next.distanceInterval = message;
      } else {
        next.timeIntervalDays = message;
      }
    }

    const lastDateText = lastServiceDate.trim();
    if (lastDateText !== '' && !isValidISODate(lastDateText)) {
      next.lastServiceDate = t('common.validation.invalidDate');
    }
    const lastDistanceValue = parseInterval(lastDistance);
    if (lastDistanceValue === undefined) {
      next.lastDistance = t('common.validation.invalidNumber');
    }

    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    setSaving(true);
    try {
      if (!editingId && !(await checkDuplicate(vehicleId, nameText))) return;
      const input: MaintenanceScheduleInput = {
        vehicleId,
        name: nameText,
        category: category.trim() === '' ? null : category.trim(),
        distanceInterval: distanceValue,
        timeIntervalDays: timeValue,
        lastServiceDate: lastDateText === '' ? null : lastDateText,
        lastDistance: lastDistanceValue,
        notes: notes.trim() === '' ? null : notes.trim(),
      };
      const result = editingId
        ? await updateMaintenanceSchedule(db, editingId, input)
        : await createMaintenanceSchedule(db, input);
      if (!result.ok) {
        // Belt and braces: the repository can still refuse, e.g. an update whose
        // row was deleted underneath us. Say so rather than closing silently.
        setErrors({ timeIntervalDays: t('schedules.form.noTrigger') });
        return;
      }
      // Reminders are generated FROM schedules, so they have to be reconciled
      // on every write or the notifications drift away from the plans.
      await syncScheduleReminders(db, vehicleId);
      // Same helper every other form uses to remember the scoped vehicle.
      await setLastVehicleId(db, vehicleId);
      router.back();
    } finally {
      setSaving(false);
    }
  }

  async function promptMarkServiced() {
    if (editingId == null || vehicleId == null || servicing) return;
    setServicing(true);
    try {
      const item = (await loadAttention(db, vehicleId)).find(
        (item) => item.schedule?.id === editingId,
      );
      if (item) router.push(await attentionLogRoute(db, item));
    } catch {
      Alert.alert(t('maintenance.logSaveFailed'));
    } finally {
      setServicing(false);
    }
  }

  const unitSuffix = odometerUnitSuffix(unit);

  return (
    <KeyboardAvoidingView
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      className="flex-1 bg-background"
    >
      {inactiveVehicleDialog}
      {duplicateDialog}
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-xl text-foreground">
          {editingId
            ? t('maintenance.unified.editRepeating')
            : t('maintenance.unified.newService')}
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
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {t('schedules.form.template')}
            </Text>
            <View className="flex-row flex-wrap gap-2">
              {SCHEDULE_TEMPLATES.map((template) => {
                const active = template.key === templateKey;
                return (
                  <Pressable
                    key={template.key}
                    accessibilityRole="radio"
                    accessibilityState={{ selected: active }}
                    onPress={() => applyTemplate(template)}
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
                      {t(`schedules.templates.${template.key}`, {
                        defaultValue: template.name,
                      })}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
            <Text className="font-sans text-xs text-foreground-muted">
              {t('schedules.form.templateHint')}
            </Text>
          </View>

          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {t('schedules.form.vehicle')}
            </Text>
            {vehicles.length > 0 && vehicleId != null ? (
              <VehicleDropdown
                vehicles={vehicles}
                selectedId={vehicleId}
                onSelect={handleSelectVehicle}
              />
            ) : (
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('schedules.form.addVehicle')}
                onPress={() => router.push('/vehicle-form')}
                className="flex-row items-center gap-3 rounded-2xl border border-dashed border-border bg-card px-4 py-3 active:opacity-80"
              >
                <Ionicons name="add" size={20} color={palette.brand} />
                <Text className="flex-1 font-sans-medium text-base text-brand">
                  {t('schedules.form.addVehicle')}
                </Text>
              </Pressable>
            )}
          </View>

          <FormField
            label={t('schedules.form.name')}
            value={name}
            onChangeText={setName}
            placeholder={t('schedules.form.namePlaceholder')}
            autoCapitalize="words"
            error={errors.name}
          />
          <FormField
            label={t('schedules.form.category')}
            value={category}
            onChangeText={setCategory}
            placeholder={t('schedules.form.categoryPlaceholder')}
            autoCapitalize="words"
          />

          <FormField
            label={t('schedules.form.distanceInterval', {
              unit: unitSuffix,
            })}
            value={distanceInterval}
            onChangeText={setDistanceInterval}
            placeholder={t('schedules.form.distanceIntervalPlaceholder')}
            keyboardType="decimal-pad"
            hint={t('schedules.form.intervalHint')}
            error={errors.distanceInterval}
            mono
          />
          <FormField
            label={t('schedules.form.timeIntervalDays')}
            value={timeIntervalDays}
            onChangeText={setTimeIntervalDays}
            placeholder={t('schedules.form.timeIntervalPlaceholder')}
            keyboardType="decimal-pad"
            error={errors.timeIntervalDays}
            mono
          />

          <View className="gap-1">
            <DateField
              label={t('schedules.form.lastServiceDate')}
              value={lastServiceDate}
              onChange={setLastServiceDate}
              error={errors.lastServiceDate}
              hint={
                lastServiceDate === ''
                  ? t('schedules.form.lastServiceDateHint')
                  : undefined
              }
            />
            {lastServiceDate !== '' ? (
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('schedules.form.clearLastServiceDate')}
                onPress={() => setLastServiceDate('')}
                hitSlop={8}
                className="self-start py-1 active:opacity-70"
              >
                <Text className="font-sans-medium text-xs text-brand">
                  {t('schedules.form.clearLastServiceDate')}
                </Text>
              </Pressable>
            ) : null}
          </View>

          <FormField
            label={t('schedules.form.lastDistance', { unit: unitSuffix })}
            value={lastDistance}
            onChangeText={setLastDistance}
            placeholder={t('schedules.form.lastDistancePlaceholder')}
            keyboardType="decimal-pad"
            error={errors.lastDistance}
            mono
          />

          <FormField
            label={t('schedules.form.notes')}
            value={notes}
            onChangeText={setNotes}
            placeholder={t('schedules.form.notesPlaceholder')}
            autoCapitalize="sentences"
            multiline
            numberOfLines={3}
            textAlignVertical="top"
          />

          <Pressable
            accessibilityRole="button"
            onPress={() => void handleSave()}
            disabled={saving}
            className="items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {saving
                ? t('schedules.form.saving')
                : editingId
                  ? t('schedules.form.saveChanges')
                  : t('schedules.form.addSchedule')}
            </Text>
          </Pressable>

          {editingId ? (
            <Pressable
              accessibilityRole="button"
              onPress={promptMarkServiced}
              disabled={servicing}
              className="items-center gap-1 rounded-2xl border border-border bg-card py-3.5 active:opacity-80"
            >
              <Text className="font-sans-semibold text-base text-foreground">
                {t('maintenance.unified.logService')}
              </Text>
              <Text className="px-6 text-center font-sans text-xs text-foreground-muted">
                {t('maintenance.unified.logServiceHint')}
              </Text>
            </Pressable>
          ) : null}
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
