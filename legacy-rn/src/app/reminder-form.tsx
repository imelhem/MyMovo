import { useInactiveVehicleGuard } from '@/hooks/useInactiveVehicleGuard';
import { useTaskDuplicateCheck } from '@/hooks/useTaskDuplicateCheck';
import { useLogValidation } from '@/hooks/useLogValidation';
import {
  AttachmentField,
  parseAttachments,
} from '@/components/attachment-field';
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
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import { useAppTheme } from '@/context/settings';
import {
  createReminder,
  getReminderById,
  getReminderTemplates,
  updateReminder,
  type PeriodUnit,
  type ReminderInput,
  type ReminderKind,
  type ReminderTemplate,
} from '@/db/reminders';
import { getListItems, type ListItem } from '@/db/lists';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import type { OdometerUnit } from '@/db/settings';
import { getPrimaryVehicle, getVehicles, type Vehicle } from '@/db/vehicles';
import { isValidISODate, isValidTime, nowTime, todayISO } from '@/utils/date';
import {
  formatKm,
  odometerUnitSuffix,
  usageMeterLabel,
  usageMeterLabelWithUnit,
} from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type DueMode = 'odometer' | 'date' | 'both';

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
  const { checkDuplicate, duplicateDialog } = useTaskDuplicateCheck();
  const { validateLog, validationDialog } = useLogValidation();
  const router = useRouter();
  const params = useLocalSearchParams<{
    id?: string;
    vehicleId?: string;
    suggestion?: string;
  }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const { ensureVehicleActive, inactiveVehicleDialog } =
    useInactiveVehicleGuard(vehicleId, !editingId);
  const [vehicleOdometer, setVehicleOdometer] = useState(0);
  const [odometerUnit, setOdometerUnit] = useState<OdometerUnit | undefined>(
    undefined,
  );
  const [kind, setKind] = useState<ReminderKind>(
    params.suggestion === 'insurance' || params.suggestion === 'taxes'
      ? 'expense'
      : 'maintenance',
  );
  const [category, setCategory] = useState(
    params.suggestion === 'insurance'
      ? 'Insurance'
      : params.suggestion === 'taxes'
        ? 'Taxes'
        : '',
  );
  const [categoryItems, setCategoryItems] = useState<ListItem[]>([]);
  const [dueMode, setDueMode] = useState<DueMode>(
    params.suggestion ? 'date' : 'odometer',
  );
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
  const [attachmentBusy, setAttachmentBusy] = useState(false);
  const [attachments, setAttachments] = useState<string[]>([]);
  const [templates, setTemplates] = useState<ReminderTemplate[]>([]);
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedTemplate, setSelectedTemplate] =
    useState<ReminderTemplate | null>(null);
  const [showTemplatePicker, setShowTemplatePicker] = useState(false);

  async function applyVehicle(vehicle: Vehicle | null) {
    if (!vehicle) {
      return;
    }
    setVehicleId(vehicle.id);
    setVehicleOdometer(vehicle.odometer);
    setOdometerUnit(vehicle.odometerUnit);
  }

  function applyTemplate(template: ReminderTemplate) {
    setSelectedTemplate(template);
    setShowTemplatePicker(false);
    setKind(template.kind);
    setCategory(template.category ?? '');
    if (template.dueMode === 'odometer') {
      setDueMode('odometer');
      if (template.dueOdometer != null) {
        setDueOdometer(String(template.dueOdometer));
      }
    } else if (template.dueMode === 'date') {
      setDueMode('date');
      setDueTime(template.time ?? nowTime());
    }
    if (template.frequencyType === 'days' || template.frequencyType === 'km') {
      setRecurring(true);
      if (template.frequencyType === 'days' && template.periodValue != null) {
        setInterval(String(template.periodValue));
        if (template.periodUnit) {
          setPeriodUnit(template.periodUnit);
        }
      } else if (
        template.frequencyType === 'km' &&
        template.frequencyValue != null
      ) {
        setInterval(String(template.frequencyValue));
      }
      if (template.repeatCount != null) {
        setRepeatCount(String(template.repeatCount));
      }
    } else if (template.frequencyType === 'hours') {
      setRecurring(true);
      if (template.frequencyValue != null) {
        setInterval(String(template.frequencyValue));
      }
      setRepeatCount('0');
    } else {
      setRecurring(false);
    }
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

      try {
        const templateList = await getReminderTemplates(db);
        if (active) {
          setTemplates(templateList);
        }
      } catch {
        // ignore
      }

      if (editingId) {
        const reminder = await getReminderById(db, editingId);
        if (!active || !reminder) return;
        const recordVehicle =
          list.find((v) => v.id === reminder.vehicleId) ?? null;
        if (recordVehicle) {
          await applyVehicle(recordVehicle);
        }
        setAttachments(parseAttachments(reminder.attachments));
        setKind(reminder.kind ?? 'maintenance');
        setCategory(reminder.category ?? '');
        if (reminder.dueOdometer != null && reminder.dueDate) {
          setDueMode('both');
          setDueOdometer(String(reminder.dueOdometer));
          setDueDate(reminder.dueDate);
          setDueTime(reminder.time ?? '');
        } else if (reminder.dueOdometer != null) {
          setDueMode('odometer');
          setDueOdometer(String(reminder.dueOdometer));
        } else if (reminder.dueDate) {
          setDueMode('date');
          setDueDate(reminder.dueDate);
          setDueTime(reminder.time ?? '');
        }
        const isRecurring =
          reminder.frequencyType === 'days' ||
          reminder.frequencyType === 'km' ||
          reminder.frequencyType === 'hours';
        setRecurring(isRecurring);
        if (isRecurring) {
          if (
            reminder.frequencyType === 'km' ||
            reminder.frequencyType === 'hours'
          ) {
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
    if (category.trim() === '') {
      next.category =
        kind === 'expense'
          ? t('maintenance.reminderForm.selectExpenseType')
          : t('maintenance.reminderForm.selectServiceType');
    }
    if (
      dueMode !== 'odometer' &&
      dueDate.trim() !== '' &&
      !isValidISODate(dueDate.trim())
    ) {
      next.date = t('common.validation.invalidDate');
    }
    if (
      dueMode !== 'odometer' &&
      dueTime.trim() !== '' &&
      !isValidTime(dueTime)
    ) {
      next.time = t('common.validation.invalidTime');
    }
    if (dueMode !== 'date' && dueOdometer.trim() !== '') {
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
      attachments: attachments.length ? JSON.stringify(attachments) : null,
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

    input.dueDate =
      dueMode !== 'odometer' && dueDate.trim() ? dueDate.trim() : null;
    input.time =
      dueMode !== 'odometer' && dueTime.trim() ? dueTime.trim() : null;
    input.dueOdometer =
      dueMode !== 'date' && dueOdometer.trim() ? Number(dueOdometer) : null;

    if (
      !(await validateLog({
        kind: 'reminder',
        numericValues: recurring
          ? { interval: intervalValue, repeatCount: repeatValue }
          : undefined,
        vehicleId,
        id: editingId,
        date: dueMode !== 'odometer' ? dueDate : '',
        category: `${kind}:${category.trim()}`,
        odometer:
          dueMode !== 'date' && dueOdometer.trim() ? Number(dueOdometer) : null,
      }))
    )
      return;

    setSaving(true);
    try {
      if (!editingId && !(await checkDuplicate(vehicleId, title))) return;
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
      className="flex-1 bg-background"
    >
      {inactiveVehicleDialog}
      {duplicateDialog}
      {validationDialog}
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
          <VehicleDropdown
            vehicles={vehicles}
            selectedId={vehicleId}
            onSelect={(id, returnedVehicle) => {
              if (returnedVehicle)
                setVehicles((current) => [
                  ...current.filter((vehicle) => vehicle.id !== id),
                  returnedVehicle,
                ]);
              setVehicleId(id);
              void (async () => {
                const v =
                  returnedVehicle ?? vehicles.find((veh) => veh.id === id);
                if (v) {
                  await applyVehicle(v);
                  await setLastVehicleId(db, id);
                }
              })();
            }}
          />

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
            onChange={(_id, item) => {
              setCategory(item?.name ?? '');
              if (item)
                setCategoryItems((current) =>
                  current.some((entry) => entry.id === item.id)
                    ? current
                    : [...current, item],
                );
            }}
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
                  {
                    key: 'date',
                    label: t('maintenance.reminderForm.byDate'),
                  },
                ] as { key: DueMode; label: string }[]
              )
                .concat(
                  !recurring
                    ? [
                        {
                          key: 'both',
                          label: t('maintenance.unified.whicheverFirst'),
                        },
                      ]
                    : [],
                )
                .map((mode) => {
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

          {dueMode !== 'odometer' ? (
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
          ) : null}
          {dueMode !== 'date' && (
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
                  {
                    key: false,
                    labelKey: 'maintenance.reminderForm.oneTime',
                  },
                  {
                    key: true,
                    labelKey: 'maintenance.reminderForm.recurring',
                  },
                ] as { key: boolean; labelKey: string }[]
              ).map((option) => {
                const active = option.key === recurring;
                return (
                  <Pressable
                    key={option.labelKey}
                    accessibilityRole="tab"
                    accessibilityState={{ selected: active }}
                    onPress={() => {
                      setRecurring(option.key);
                      if (option.key && dueMode === 'both') setDueMode('date');
                    }}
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

          {templates.length > 0 && (
            <View className="mb-4 gap-1.5">
              <View className="flex-row items-center justify-between">
                <Text className="font-sans-medium text-sm text-foreground">
                  {t('maintenance.reminderForm.template')}
                </Text>
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={t('reports.header.changeVehicle')}
                  onPress={() => setShowTemplatePicker(!showTemplatePicker)}
                  className="flex-row items-center gap-1 rounded-lg bg-background-elevated px-2 py-1 active:opacity-70"
                >
                  <Text className="font-sans text-sm text-foreground">
                    {selectedTemplate
                      ? selectedTemplate.name
                      : t('maintenance.reminderForm.selectTemplate')}
                  </Text>
                  <Ionicons
                    name={showTemplatePicker ? 'chevron-up' : 'chevron-down'}
                    size={16}
                    color={palette.foregroundMuted}
                  />
                </Pressable>
              </View>
              {showTemplatePicker ? (
                <View className="overflow-hidden rounded-2xl border border-border bg-card">
                  {templates.map((template, idx) => (
                    <Pressable
                      key={template.id}
                      onPress={() => applyTemplate(template)}
                      className={`px-3 py-2.5 ${idx > 0 ? 'border-t border-border' : ''} active:opacity-70`}
                    >
                      <View className="flex-row items-center justify-between">
                        <Text className="font-sans-medium text-sm text-foreground">
                          {template.name}
                        </Text>
                        <Text className="font-sans text-xs text-foreground-muted">
                          {template.category ? `${template.category} · ` : ''}
                          {template.dueMode === 'odometer'
                            ? template.frequencyType === 'km' &&
                              template.frequencyValue
                              ? `${template.frequencyValue} km`
                              : template.dueOdometer
                                ? `${template.dueOdometer} km`
                                : ''
                            : template.frequencyType === 'days' &&
                                template.periodValue
                              ? `${t('maintenance.reminderForm.every')} ${template.periodValue} ${template.periodUnit}(s)`
                              : template.dueMode === 'date'
                                ? t('maintenance.reminderForm.dueDate')
                                : ''}
                        </Text>
                      </View>
                      {template.description ? (
                        <Text
                          className="mt-0.5 font-sans text-xs text-foreground-muted"
                          numberOfLines={1}
                        >
                          {template.description}
                        </Text>
                      ) : null}
                    </Pressable>
                  ))}
                </View>
              ) : null}
            </View>
          )}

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

          <AttachmentField
            value={attachments}
            onChange={setAttachments}
            onBusyChange={setAttachmentBusy}
          />
          <View className="flex-row gap-2">
            <Pressable
              accessibilityRole="button"
              onPress={() => void handleSave()}
              disabled={saving || attachmentBusy}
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
          </View>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
