import { useInactiveVehicleGuard } from '@/hooks/useInactiveVehicleGuard';
import { useLogValidation } from '@/hooks/useLogValidation';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useRef, useState } from 'react';
import {
  Alert,
  KeyboardAvoidingView,
  Platform,
  Pressable,
  ScrollView,
  Text,
  View,
} from 'react-native';

import {
  AttachmentField,
  parseAttachments,
} from '@/components/attachment-field';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import { DateField } from '@/components/date-field';
import { FormField } from '@/components/form-field';
import { ListSelectField } from '@/components/list-select-field';
import { TimeField } from '@/components/time-field';
import { useAppTheme } from '@/context/settings';
import { createReading, getReadingById, updateReading } from '@/db/readings';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import type { OdometerUnit } from '@/db/settings';
import {
  getLatestOdometerReading,
  getPrimaryVehicle,
  getVehicles,
  type Vehicle,
} from '@/db/vehicles';
import { isValidISODate, isValidTime, nowTime, todayISO } from '@/utils/date';
import { formatKm, usageMeterLabelWithUnit } from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type FieldErrors = {
  date?: string;
  time?: string;
  odometer?: string;
};

export default function ReadingFormScreen() {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const { validateLog, validationDialog } = useLogValidation();
  const router = useRouter();
  const params = useLocalSearchParams<{ id?: string; vehicleId?: string }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const { ensureVehicleActive, inactiveVehicleDialog } =
    useInactiveVehicleGuard(vehicleId, !editingId);
  const [odometerUnit, setOdometerUnit] = useState<OdometerUnit | undefined>(
    undefined,
  );
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [lastReading, setLastReading] = useState<number | null>(null);
  const [date, setDate] = useState(todayISO());
  const [time, setTime] = useState(nowTime());
  const [odometer, setOdometer] = useState('');
  const [driverId, setDriverId] = useState<number | null>(null);
  const [notes, setNotes] = useState('');
  const [attachments, setAttachments] = useState<string[]>([]);
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);
  const [attachmentBusy, setAttachmentBusy] = useState(false);
  const vehicleRequest = useRef(0);
  const [vehicleLoading, setVehicleLoading] = useState(false);

  async function applyVehicle(vehicle: Vehicle | null) {
    if (!vehicle) {
      return;
    }
    setVehicleId(vehicle.id);
    setOdometerUnit(vehicle.odometerUnit);
    const request = ++vehicleRequest.current;
    setVehicleLoading(true);
    try {
      const reading = await getLatestOdometerReading(
        db,
        vehicle.id,
        editingId != null ? { table: 'readings', id: editingId } : undefined,
      );
      if (request !== vehicleRequest.current) return;
      setLastReading(reading);
      if (!editingId) {
        setOdometer(reading != null ? String(reading + 1) : '');
      }
    } finally {
      if (request === vehicleRequest.current) setVehicleLoading(false);
    }
  }

  useEffect(() => {
    let active = true;
    async function load() {
      const list = await getVehicles(db);
      setVehicles(list);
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
        const reading = await getReadingById(db, editingId);
        if (!active || !reading) return;
        const recordVehicle =
          list.find((v) => v.id === reading.vehicleId) ?? null;
        if (recordVehicle) {
          await applyVehicle(recordVehicle);
        }
        setDate(reading.date);
        setTime(reading.time ?? '');
        setOdometer(String(reading.odometer));
        setDriverId(reading.driverId);
        setNotes(reading.notes ?? '');
        setAttachments(parseAttachments(reading.attachments));
      }
    }
    load();

    return () => {
      active = false;
      vehicleRequest.current += 1;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [db, editingId, params.vehicleId]);

  async function handleSave() {
    if (saving || vehicleLoading || attachmentBusy) return;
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
    const odometerValue = odometer.trim() === '' ? null : Number(odometer);
    if (
      odometerValue == null ||
      Number.isNaN(odometerValue) ||
      odometerValue <= 0
    ) {
      next.odometer = t('common.validation.invalidOdometer');
    }

    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    if (
      !(await validateLog({
        kind: 'reading',
        vehicleId,
        id: editingId,
        date,
        time,
        odometer: odometerValue,
      }))
    )
      return;

    setSaving(true);
    try {
      const input = {
        vehicleId,
        date: date.trim(),
        time: time.trim() === '' ? null : time.trim(),
        odometer: odometerValue ?? 0,
        driverId,
        notes: notes.trim() === '' ? null : notes.trim(),
        attachments:
          attachments.length > 0 ? JSON.stringify(attachments) : null,
      };
      if (editingId) {
        await updateReading(db, editingId, input);
      } else {
        await createReading(db, input);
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
      {validationDialog}
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-xl text-foreground">
          {editingId
            ? t('maintenance.readingForm.edit')
            : t('maintenance.readingForm.new')}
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
            label={usageMeterLabelWithUnit(odometerUnit)}
            value={odometer}
            onChangeText={setOdometer}
            placeholder={t('maintenance.readingForm.odometerPlaceholder')}
            keyboardType="decimal-pad"
            error={errors.odometer}
            hint={
              lastReading != null
                ? t('maintenance.readingForm.lastRecorded', {
                    value: formatKm(lastReading, odometerUnit),
                  })
                : undefined
            }
            mono
          />
          <ListSelectField
            label={t('maintenance.readingForm.driver')}
            listCategory="driver"
            valueId={driverId}
            onChange={setDriverId}
            placeholder={t('maintenance.readingForm.selectDriver')}
          />
          <FormField
            label={t('maintenance.readingForm.note')}
            value={notes}
            onChangeText={setNotes}
            placeholder={t('maintenance.readingForm.notePlaceholder')}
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
            disabled={saving || vehicleLoading || attachmentBusy}
            className="items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {saving
                ? t('common.saving')
                : editingId
                  ? t('common.saveChanges')
                  : t('maintenance.readingForm.addReading')}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
