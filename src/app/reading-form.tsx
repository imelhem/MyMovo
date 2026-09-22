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

import {
  AttachmentField,
  parseAttachments,
} from '@/components/attachment-field';
import { DateField } from '@/components/date-field';
import { FormField } from '@/components/form-field';
import { ListSelectField } from '@/components/list-select-field';
import { TimeField } from '@/components/time-field';
import { useAppTheme } from '@/context/settings';
import {
  createReading,
  getReadingById,
  updateReading,
} from '@/db/readings';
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
import { formatKm, odometerUnitSuffix } from '@/utils/format';

type FieldErrors = {
  date?: string;
  time?: string;
  odometer?: string;
};

export default function ReadingFormScreen() {
  const { palette } = useAppTheme();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{ id?: string; vehicleId?: string }>();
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
  const [driverId, setDriverId] = useState<number | null>(null);
  const [notes, setNotes] = useState('');
  const [attachments, setAttachments] = useState<string[]>([]);
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);

  async function applyVehicle(vehicle: Vehicle | null) {
    if (!vehicle) {
      return;
    }
    setVehicleId(vehicle.id);
    setVehicleLabel(displayName(vehicle));
    setOdometerUnit(vehicle.odometerUnit);
    setLastReading(
      await getLatestOdometerReading(
        db,
        vehicle.id,
        editingId != null ? { table: 'readings', id: editingId } : undefined,
      ),
    );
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

      if (editingId) {
        const reading = await getReadingById(db, editingId);
        if (!active || !reading) return;
        const recordVehicle = list.find((v) => v.id === reading.vehicleId) ?? null;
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
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [db, editingId, params.vehicleId]);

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
    const odometerValue = odometer.trim() === '' ? null : Number(odometer);
    if (odometerValue == null || Number.isNaN(odometerValue) || odometerValue <= 0) {
      next.odometer = 'Enter a valid odometer reading.';
    } else if (lastReading != null && odometerValue <= lastReading) {
      next.odometer = `Must be greater than the last recorded value (${formatKm(lastReading, odometerUnit)}).`;
    }

    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    setSaving(true);
    try {
      const input = {
        vehicleId,
        date: date.trim(),
        time: time.trim() === '' ? null : time.trim(),
        odometer: odometerValue ?? 0,
        driverId,
        notes: notes.trim() === '' ? null : notes.trim(),
        attachments: attachments.length > 0 ? JSON.stringify(attachments) : null,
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
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-xl text-foreground">
          {editingId ? 'Edit Reading' : 'New Reading'}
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
          <FormField
            label={`Current odometer (${odometerUnitSuffix(odometerUnit)})`}
            value={odometer}
            onChangeText={setOdometer}
            placeholder="e.g. 45000"
            keyboardType="number-pad"
            error={errors.odometer}
            hint={
              lastReading != null
                ? `Last recorded: ${formatKm(lastReading, odometerUnit)} (must be greater)`
                : undefined
            }
            mono
          />
          <ListSelectField
            label="Driver"
            listCategory="driver"
            valueId={driverId}
            onChange={setDriverId}
            placeholder="Select driver"
          />
          <FormField
            label="Note"
            value={notes}
            onChangeText={setNotes}
            placeholder="Additional note…"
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
              {saving ? 'Saving…' : editingId ? 'Save changes' : 'Add reading'}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
