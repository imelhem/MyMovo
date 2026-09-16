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
import { createMaintenance,
  getMaintenanceById,
  updateMaintenance,
} from '@/db/maintenance';
import type { OdometerUnit } from '@/db/settings';
import { getLastVehicleId } from '@/db/settings';
import {
  getLatestOdometerReading,
  getPrimaryVehicle,
  getVehicleById,
} from '@/db/vehicles';
import { isValidISODate, todayISO } from '@/utils/date';
import { formatKm, odometerUnitSuffix } from '@/utils/format';

const SERVICE_TYPES = ['Oil change', 'Tires', 'Brakes', 'Battery', 'Inspection', 'Other'];

type FieldErrors = {
  date?: string;
  serviceType?: string;
};

export default function MaintenanceFormScreen() {
  const { palette } = useAppTheme();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{ id?: string }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const [odometerUnit, setOdometerUnit] = useState<OdometerUnit | undefined>(
    undefined,
  );
  const [lastReading, setLastReading] = useState<number | null>(null);
  const [date, setDate] = useState(todayISO());
  const [odometer, setOdometer] = useState('');
  const [serviceType, setServiceType] = useState('');
  const [description, setDescription] = useState('');
  const [partsCost, setPartsCost] = useState('');
  const [laborCost, setLaborCost] = useState('');
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    let active = true;
    async function load() {
      const lastId = await getLastVehicleId(db);
      const vehicle =
        lastId != null
          ? ((await getVehicleById(db, lastId)) ?? (await getPrimaryVehicle(db)))
          : await getPrimaryVehicle(db);
      if (!active) return;
      setVehicleId(vehicle?.id ?? null);
      setOdometerUnit(vehicle?.odometerUnit);
      setLastReading(
        vehicle
          ? await getLatestOdometerReading(
              db,
              vehicle.id,
              editingId != null
                ? { table: 'maintenance_records', id: editingId }
                : undefined,
            )
          : null,
      );

      if (editingId) {
        const record = await getMaintenanceById(db, editingId);
        if (!active || !record) return;
        setDate(record.date);
        setOdometer(record.odometer != null ? String(record.odometer) : '');
        setServiceType(record.serviceType);
        setDescription(record.description ?? '');
        setPartsCost(record.partsCost > 0 ? String(record.partsCost) : '');
        setLaborCost(record.laborCost > 0 ? String(record.laborCost) : '');
      }
    }
    load();
    return () => {
      active = false;
    };
  }, [db, editingId]);

  const partsValue = parseFloat(partsCost);
  const laborValue = parseFloat(laborCost);
  const total =
    (!Number.isNaN(partsValue) ? partsValue : 0) +
    (!Number.isNaN(laborValue) ? laborValue : 0);

  async function handleSave() {
    if (vehicleId == null) {
      Alert.alert('No vehicle', 'Create a vehicle in the Garage first.');
      return;
    }

    const next: FieldErrors = {};
    if (!isValidISODate(date)) {
      next.date = 'Use the format YYYY-MM-DD.';
    }
    if (serviceType.trim() === '') {
      next.serviceType = 'Service type is required.';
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
        odometer: odometer.trim() === '' ? null : Number(odometer),
        serviceType: serviceType.trim(),
        description: description.trim() === '' ? null : description.trim(),
        partsCost: Number.isNaN(partsValue) ? 0 : partsValue,
        laborCost: Number.isNaN(laborValue) ? 0 : laborValue,
        totalCost: total,
      };
      if (editingId) {
        await updateMaintenance(db, editingId, input);
      } else {
        await createMaintenance(db, input);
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
          {editingId ? 'Edit Maintenance' : 'New Maintenance'}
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
          <DateField
            label="Date"
            value={date}
            onChange={setDate}
            error={errors.date}
          />
          <FormField
            label={`Odometer (${odometerUnitSuffix(odometerUnit)})`}
            value={odometer}
            onChangeText={setOdometer}
            placeholder="e.g. 48000"
            keyboardType="number-pad"
            hint={
              lastReading != null
                ? `Last recorded: ${formatKm(lastReading, odometerUnit)}`
                : undefined
            }
            mono
          />
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              Service type
            </Text>
            <View className="flex-row flex-wrap gap-2">
              {SERVICE_TYPES.map((option) => {
                const active = option === serviceType;
                return (
                  <Pressable
                    key={option}
                    accessibilityRole="radio"
                    accessibilityState={{ selected: active }}
                    onPress={() => setServiceType(option)}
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
                      {option}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
            {errors.serviceType ? (
              <Text className="font-sans text-xs text-danger">{errors.serviceType}</Text>
            ) : null}
          </View>
          <FormField
            label="Description (optional)"
            value={description}
            onChangeText={setDescription}
            placeholder="e.g. Replaced oil and filter"
            autoCapitalize="sentences"
          />
          <FormField
            label="Parts cost"
            value={partsCost}
            onChangeText={setPartsCost}
            placeholder="e.g. 45.00"
            keyboardType="decimal-pad"
            mono
          />
          <FormField
            label="Labor cost"
            value={laborCost}
            onChangeText={setLaborCost}
            placeholder="e.g. 30.00"
            keyboardType="decimal-pad"
            mono
          />
          <FormField
            label="Total cost (parts + labor)"
            value={total > 0 ? total.toFixed(2) : ''}
            editable={false}
            placeholder="Computed automatically"
            mono
          />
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
                  : 'Add record'}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
