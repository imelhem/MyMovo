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
  TextInput,
  View,
} from 'react-native';

import {
  AttachmentField,
  parseAttachments,
} from '@/components/attachment-field';
import { DateField } from '@/components/date-field';
import { FormField } from '@/components/form-field';
import { ListSelectField } from '@/components/list-select-field';
import { MultiTypeModal } from '@/components/multi-type-modal';
import { TimeField } from '@/components/time-field';
import { useAppTheme } from '@/context/settings';
import { getListItems, type ListItem } from '@/db/lists';
import {
  MAINTENANCE_KINDS,
  createMaintenance,
  getMaintenanceById,
  updateMaintenance,
  type MaintenanceKind,
} from '@/db/maintenance';
import { completeReminder, getReminderById } from '@/db/reminders';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import type { OdometerUnit } from '@/db/settings';
import {
  displayName,
  getLatestOdometerReading,
  getPrimaryVehicle,
  getVehicles,
  type Vehicle,
} from '@/db/vehicles';
import { isValidISODate, isValidTime, nowTime, todayISO } from '@/utils/date';
import { formatKm, formatMoney, odometerUnitSuffix } from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type FieldErrors = {
  date?: string;
  time?: string;
  odometer?: string;
  serviceTypes?: string;
  costs?: string;
  discount?: string;
  total?: string;
};

export default function MaintenanceFormScreen() {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{
    id?: string;
    vehicleId?: string;
    reminderId?: string;
  }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicleLabel, setVehicleLabel] = useState('');
  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const [odometerUnit, setOdometerUnit] = useState<OdometerUnit | undefined>(
    undefined,
  );
  const [lastReading, setLastReading] = useState<number | null>(null);
  const [date, setDate] = useState(todayISO());
  const [time, setTime] = useState(nowTime());
  const [odometer, setOdometer] = useState('');
  const [title, setTitle] = useState('');
  const [kind, setKind] = useState<MaintenanceKind>('preventive');
  const [selected, setSelected] = useState<string[]>([]);
  const [extraTypes, setExtraTypes] = useState<string[]>([]);
  const [typesOpen, setTypesOpen] = useState(false);
  const [costs, setCosts] = useState<Record<string, string>>({});
  const [discount, setDiscount] = useState('');
  const [locationId, setLocationId] = useState<number | null>(null);
  const [driverId, setDriverId] = useState<number | null>(null);
  const [paymentName, setPaymentName] = useState('');
  const [paymentItems, setPaymentItems] = useState<ListItem[]>([]);
  const [notes, setNotes] = useState('');
  const [attachments, setAttachments] = useState<string[]>([]);
  const [reminderId, setReminderId] = useState<number | null>(null);
  const [partsCostKeep, setPartsCostKeep] = useState(0);
  const [laborCostKeep, setLaborCostKeep] = useState(0);
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);

  async function applyVehicle(vehicle: Vehicle | null) {
    if (!vehicle) {
      return;
    }
    setVehicleId(vehicle.id);
    setVehicleLabel(displayName(vehicle));
    setOdometerUnit(vehicle.odometerUnit);
    const reading = await getLatestOdometerReading(
      db,
      vehicle.id,
      editingId != null
        ? { table: 'maintenance_records', id: editingId }
        : undefined,
    );
    setLastReading(reading);
    if (!editingId && reading != null) {
      setOdometer(String(reading + 1));
    }
  }

  useEffect(() => {
    let active = true;
    async function load() {
      const list = await getVehicles(db);
      if (!active) return;
      const lastId = await getLastVehicleId(db);
      let vehicle =
        params.vehicleId != null
          ? (list.find((v) => v.id === Number(params.vehicleId)) ?? null)
          : null;
      if (!vehicle) {
        vehicle =
          (lastId != null ? list.find((v) => v.id === lastId) : null) ??
          list[0] ??
          (await getPrimaryVehicle(db));
      }
      if (!active) return;
      await applyVehicle(vehicle);
      if (vehicle) {
        void setLastVehicleId(db, vehicle.id);
      }

      const methods = await getListItems(db, 'payment_method');
      if (!active) return;
      setPaymentItems(methods);

      if (editingId) {
        const record = await getMaintenanceById(db, editingId);
        if (!active || !record) return;
        const recordVehicle =
          list.find((v) => v.id === record.vehicleId) ?? null;
        if (recordVehicle) {
          await applyVehicle(recordVehicle);
        }
        setDate(record.date);
        setTime(record.time ?? '');
        setOdometer(record.odometer != null ? String(record.odometer) : '');
        setTitle(record.title ?? '');
        setKind(record.type);
        setSelected(record.serviceTypes);
        const nextCosts: Record<string, string> = {};
        for (const item of record.items) {
          nextCosts[item.serviceType.toLowerCase()] =
            item.amount > 0 ? String(item.amount) : '';
        }
        setCosts(nextCosts);
        setDiscount(record.discount > 0 ? String(record.discount) : '');
        setLocationId(record.locationId);
        setDriverId(record.driverId);
        setPaymentName(record.paymentMethod ?? '');
        setNotes(record.notes ?? '');
        setAttachments(parseAttachments(record.attachments));
        setPartsCostKeep(record.partsCost);
        setLaborCostKeep(record.laborCost);
      }

      if (!editingId && params.reminderId) {
        const reminder = await getReminderById(db, Number(params.reminderId));
        if (!active || !reminder) return;
        setReminderId(reminder.id);
        if (reminder.title) {
          setTitle(reminder.title);
        }
        if (reminder.category) {
          setSelected([reminder.category]);
        }
        if (reminder.dueOdometer != null) {
          setOdometer(String(reminder.dueOdometer));
        }
        if (reminder.description) {
          setNotes(reminder.description);
        }
      }
    }
    load();
    return () => {
      active = false;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [db, editingId]);

  function toggleType(name: string) {
    setSelected((prev) =>
      prev.some((c) => c.toLowerCase() === name.toLowerCase())
        ? prev.filter((c) => c.toLowerCase() !== name.toLowerCase())
        : [...prev, name],
    );
  }

  function handleAddedType(name: string) {
    setExtraTypes((prev) =>
      prev.some((c) => c.toLowerCase() === name.toLowerCase())
        ? prev
        : [...prev, name],
    );
    setSelected((prev) =>
      prev.some((c) => c.toLowerCase() === name.toLowerCase())
        ? prev
        : [...prev, name],
    );
  }

  function costOf(name: string): number {
    const parsed = parseFloat(costs[name.toLowerCase()] ?? '');
    return Number.isFinite(parsed) && parsed > 0 ? parsed : 0;
  }

  const discountText = discount.trim();
  const discountParsed = discountText === '' ? 0 : Number(discountText);
  const discountClean =
    Number.isFinite(discountParsed) && discountParsed > 0 ? discountParsed : 0;
  const itemsTotal = selected.reduce((sum, name) => sum + costOf(name), 0);
  const total = Math.max(0, itemsTotal - discountClean);

  async function handleSave() {
    if (vehicleId == null) {
      Alert.alert(
        t('maintenance.noVehicle'),
        t('maintenance.createVehicleFirst'),
      );
      return;
    }

    const next: FieldErrors = {};
    if (!isValidISODate(date)) {
      next.date = t('common.validation.invalidDate');
    }
    if (time.trim() !== '' && !isValidTime(time)) {
      next.time = t('common.validation.invalidTime');
    }
    const odometerText = odometer.trim();
    const odometerValue = odometerText === '' ? null : Number(odometerText);
    if (
      odometerValue != null &&
      (Number.isNaN(odometerValue) || odometerValue < 0)
    ) {
      next.odometer = t('common.validation.invalidOdometer');
    }
    if (selected.length === 0) {
      next.serviceTypes = t('maintenance.serviceForm.selectType');
    }
    let costsValid = true;
    for (const name of selected) {
      const text = (costs[name.toLowerCase()] ?? '').trim();
      if (
        text !== '' &&
        !(Number.isFinite(Number(text)) && Number(text) >= 0)
      ) {
        costsValid = false;
        break;
      }
    }
    if (!costsValid) {
      next.costs = t('common.validation.costsMustBeNumbers');
    }
    if (
      discountText !== '' &&
      !(Number.isFinite(discountParsed) && discountParsed >= 0)
    ) {
      next.discount = t('common.validation.invalidDiscount');
    } else if (discountClean > itemsTotal) {
      next.discount = t('common.validation.discountTooHigh');
    }
    if (total <= 0) {
      next.total = t('common.validation.costGreaterThanZero');
    }

    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    setSaving(true);
    try {
      const cleanTitle = title.trim();
      const input = {
        vehicleId,
        date: date.trim(),
        time: time.trim() === '' ? null : time.trim(),
        title: cleanTitle === '' ? null : cleanTitle,
        type: kind,
        serviceType: selected[0],
        serviceTypes: selected,
        items: selected.map((name) => ({
          serviceType: name,
          amount: costOf(name),
        })),
        description: null,
        cost: total,
        partsCost: partsCostKeep,
        laborCost: laborCostKeep,
        totalCost: total,
        discount: discountClean,
        odometer: odometerValue,
        locationId,
        driverId,
        paymentMethod: paymentName.trim() === '' ? null : paymentName.trim(),
        notes: notes.trim() === '' ? null : notes.trim(),
        attachments:
          attachments.length > 0 ? JSON.stringify(attachments) : null,
      };
      if (editingId) {
        await updateMaintenance(db, editingId, input);
      } else {
        await createMaintenance(db, input);
        if (reminderId != null) {
          await completeReminder(db, reminderId, { odometer: odometerValue });
        }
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
            ? t('maintenance.serviceForm.edit')
            : t('maintenance.serviceForm.new')}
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
              {vehicleLabel || t('maintenance.serviceForm.vehicle')}
            </Text>
          </View>
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {t('maintenance.serviceForm.nature')}
            </Text>
            <View className="flex-row flex-wrap gap-2">
              {MAINTENANCE_KINDS.map((option) => {
                const active = option === kind;
                return (
                  <Pressable
                    key={option}
                    accessibilityRole="radio"
                    accessibilityState={{ selected: active }}
                    onPress={() => setKind(option)}
                    className={`rounded-full border px-3 py-1.5 ${active ? 'border-brand bg-brand' : 'border-border bg-card'}`}
                  >
                    <Text
                      className={`text-sm ${active ? 'font-sans-semibold text-on-brand' : 'font-sans text-foreground'}`}
                    >
                      {t(`maintenance.serviceForm.kind.${option}`)}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </View>
          <FormField
            label={t('maintenance.serviceForm.title')}
            value={title}
            onChangeText={setTitle}
            placeholder={t('maintenance.serviceForm.titlePlaceholder')}
            autoCapitalize="sentences"
          />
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
          <FormField
            label={t('maintenance.serviceForm.odometer', {
              unit: odometerUnitSuffix(odometerUnit),
            })}
            value={odometer}
            onChangeText={setOdometer}
            placeholder={t('maintenance.serviceForm.odometerPlaceholder')}
            keyboardType="number-pad"
            error={errors.odometer}
            hint={
              lastReading != null
                ? t('maintenance.serviceForm.lastRecorded', {
                    value: formatKm(lastReading, odometerUnit),
                  })
                : undefined
            }
            mono
          />
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {selected.length > 0
                ? t('maintenance.serviceForm.serviceType', {
                    count: selected.length,
                  })
                : t('maintenance.serviceForm.serviceTypeLabel')}
            </Text>
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t(
                'maintenance.serviceForm.selectServiceTypes',
              )}
              onPress={() => setTypesOpen(true)}
              className={`flex-row items-center gap-3 rounded-2xl border bg-card py-2.5 pl-4 pr-2.5 ${
                errors.serviceTypes ? 'border-danger' : 'border-border'
              }`}
            >
              <Text
                className={`flex-1 font-sans text-base ${
                  selected.length > 0
                    ? 'text-foreground'
                    : 'text-foreground-muted'
                }`}
                numberOfLines={1}
              >
                {selected.length > 0
                  ? selected.join(t('common.listSeparator'))
                  : t('maintenance.serviceForm.selectServiceTypes')}
              </Text>
              <View className="h-9 w-9 items-center justify-center rounded-full bg-brand">
                <Ionicons name="add" size={22} color={palette.onBrand} />
              </View>
            </Pressable>
            {errors.serviceTypes ? (
              <Text className="font-sans text-xs text-danger">
                {errors.serviceTypes}
              </Text>
            ) : null}
          </View>
          {selected.length > 0 ? (
            <View className="gap-1.5">
              <Text className="font-sans-medium text-sm text-foreground">
                {t('maintenance.serviceForm.costPerType')}
              </Text>
              {selected.map((name) => (
                <View key={name} className="flex-row items-center gap-2">
                  <Text
                    className="flex-1 font-sans text-sm text-foreground"
                    numberOfLines={1}
                  >
                    {name}
                  </Text>
                  <TextInput
                    value={costs[name.toLowerCase()] ?? ''}
                    onChangeText={(text) =>
                      setCosts((prev) => ({
                        ...prev,
                        [name.toLowerCase()]: text,
                      }))
                    }
                    placeholder="0.00"
                    placeholderTextColor={palette.foregroundMuted}
                    keyboardType="decimal-pad"
                    className="w-28 rounded-2xl border border-border bg-card px-4 py-3 font-mono text-base text-foreground"
                  />
                  <Pressable
                    accessibilityRole="button"
                    accessibilityLabel={t(
                      'maintenance.serviceForm.removeType',
                      { name },
                    )}
                    onPress={() => toggleType(name)}
                    className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
                  >
                    <Ionicons
                      name="close"
                      size={18}
                      color={palette.foregroundMuted}
                    />
                  </Pressable>
                </View>
              ))}
              {errors.costs ? (
                <Text className="font-sans text-xs text-danger">
                  {errors.costs}
                </Text>
              ) : null}
            </View>
          ) : null}
          <FormField
            label={t('maintenance.serviceForm.discount')}
            value={discount}
            onChangeText={setDiscount}
            placeholder={t('maintenance.expenseForm.discountPlaceholder')}
            keyboardType="decimal-pad"
            error={errors.discount}
            mono
          />
          <View className="flex-row items-center justify-between rounded-2xl border border-brand/40 bg-brand/10 p-4">
            <Text className="font-sans-medium text-sm text-foreground-muted">
              {t('maintenance.serviceForm.total')}
            </Text>
            <Text className="font-mono-bold text-2xl text-brand">
              {formatMoney(total)}
            </Text>
          </View>
          {errors.total ? (
            <Text className="font-sans text-xs text-danger">
              {errors.total}
            </Text>
          ) : null}
          <ListSelectField
            label={t('maintenance.serviceForm.location')}
            listCategory="place"
            valueId={locationId}
            onChange={setLocationId}
            placeholder={t('maintenance.serviceForm.selectLocation')}
          />
          <ListSelectField
            label={t('maintenance.serviceForm.driver')}
            listCategory="driver"
            valueId={driverId}
            onChange={setDriverId}
            placeholder={t('maintenance.serviceForm.selectDriver')}
          />
          <ListSelectField
            label={t('maintenance.serviceForm.payment')}
            listCategory="payment_method"
            valueId={
              paymentItems.find(
                (i) =>
                  i.name.toLowerCase() === paymentName.trim().toLowerCase(),
              )?.id ?? null
            }
            onChange={(id) =>
              setPaymentName(paymentItems.find((i) => i.id === id)?.name ?? '')
            }
            placeholder={t('maintenance.serviceForm.selectPayment')}
          />
          <FormField
            label={t('maintenance.serviceForm.notes')}
            value={notes}
            onChangeText={setNotes}
            placeholder={t('maintenance.form.notesPlaceholder')}
            autoCapitalize="sentences"
            multiline
            numberOfLines={3}
            textAlignVertical="top"
          />
          <AttachmentField value={attachments} onChange={setAttachments} />
          <Pressable
            accessibilityRole="button"
            onPress={handleSave}
            disabled={saving}
            className="items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {saving
                ? t('maintenance.serviceForm.saving')
                : editingId
                  ? t('maintenance.serviceForm.saveChanges')
                  : t('maintenance.serviceForm.addService')}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
      <MultiTypeModal
        visible={typesOpen}
        onClose={() => setTypesOpen(false)}
        title={t('maintenance.serviceForm.typesTitle')}
        listCategory="service_type"
        selected={selected}
        onToggle={toggleType}
        onAdded={handleAddedType}
        extraNames={extraTypes}
      />
    </KeyboardAvoidingView>
  );
}
