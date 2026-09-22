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
  Switch,
  Text,
  View,
} from 'react-native';

import { FormField } from '@/components/form-field';
import { DateField } from '@/components/date-field';
import { TimeField } from '@/components/time-field';
import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import type { OdometerUnit } from '@/db/settings';
import {
  createFuelLog,
  getFuelLogById,
  getFuelLogNeighbors,
  getLatestFuelLog,
  updateFuelLog,
} from '@/db/fuelLogs';
import {
  getVehicleById,
  getPrimaryVehicle,
  getLatestOdometerReading,
  hybridBaseFuel,
  HYBRID_FUEL_OPTIONS,
} from '@/db/vehicles';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import { isValidISODate, isValidTime, nowTime, todayISO } from '@/utils/date';
import {
  fillUnitSuffix,
  formatKm,
  odometerUnitSuffix,
  toBaseLiters,
  toPricePerBaseLiter,
} from '@/utils/format';

type FieldErrors = {
  date?: string;
  time?: string;
  odometer?: string;
  liters?: string;
  price?: string;
  cost?: string;
};

type SyncedField = 'liters' | 'price' | 'cost';

function parseNum(text: string): number | null {
  const trimmed = text.trim();
  if (trimmed === '') {
    return null;
  }
  const n = Number(trimmed);
  return Number.isFinite(n) ? n : null;
}

function fmt2(n: number): string {
  return n.toFixed(2);
}

export default function FuelLogFormScreen() {
  const { palette } = useAppTheme();
  const db = useSQLiteContext();
  useSettingsSnapshot();
  const router = useRouter();
  const params = useLocalSearchParams<{ id?: string; vehicleId?: string }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const [vehicleFuelType, setVehicleFuelType] = useState<string | null>(null);
  const [odometerUnit, setOdometerUnit] = useState<OdometerUnit | undefined>(
    undefined,
  );
  const [isPlugin, setIsPlugin] = useState(false);
  const [chargeMode, setChargeMode] = useState(false);
  const [date, setDate] = useState(todayISO());
  const [time, setTime] = useState(nowTime());
  const [odometer, setOdometer] = useState('');
  const [fuelType, setFuelType] = useState('');
  const [liters, setLiters] = useState('');
  const [pricePerUnit, setPricePerUnit] = useState('');
  const [station, setStation] = useState('');
  const [isFullTank, setIsFullTank] = useState(false);
  const [lastOdometer, setLastOdometer] = useState<number | null>(null);
  const [lastDate, setLastDate] = useState<string | null>(null);
  const [totalCost, setTotalCost] = useState('');
  const [derived, setDerived] = useState<SyncedField>('cost');
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);

  const plugIn = (vehicleFuelType?.startsWith('Hybrid') ?? false) && isPlugin;
  const baseFuel = hybridBaseFuel(vehicleFuelType);
  const charge = plugIn && chargeMode;

  useEffect(() => {
    let active = true;
    async function load() {
      let vehicle =
        params.vehicleId != null
          ? await getVehicleById(db, Number(params.vehicleId))
          : null;
      if (!vehicle) {
        const lastId = await getLastVehicleId(db);
        vehicle = lastId != null ? await getVehicleById(db, lastId) : null;
      }
      if (!vehicle) {
        vehicle = await getPrimaryVehicle(db);
      }
      if (!active) return;
      if (vehicle) {
        void setLastVehicleId(db, vehicle.id);
      }
      setVehicleId(vehicle?.id ?? null);
      setVehicleFuelType(vehicle?.fuelType ?? null);
      setOdometerUnit(vehicle?.odometerUnit);
      const plugin =
        (vehicle?.fuelType?.startsWith('Hybrid') ?? false) &&
        vehicle?.isPluginHybrid === true;
      setIsPlugin(plugin);
      if (vehicle?.fuelType) {
        setFuelType(
          vehicle.fuelType.startsWith('Hybrid')
            ? hybridBaseFuel(vehicle.fuelType)
            : vehicle.fuelType,
        );
      }
      const latest = vehicle
        ? await getLatestFuelLog(db, vehicle.id, editingId ?? undefined)
        : null;
      if (!active) return;
      setLastOdometer(
        vehicle
          ? await getLatestOdometerReading(
              db,
              vehicle.id,
              editingId != null ? { table: 'fuel_logs', id: editingId } : undefined,
            )
          : null,
      );
      setLastDate(latest?.date ?? null);
      if (!editingId && latest?.pricePerLiter != null) {
        setPricePerUnit(String(latest.pricePerLiter));
      }

      if (editingId) {
        const log = await getFuelLogById(db, editingId);
        if (!active || !log) return;
        setDate(log.date);
        setTime(log.time ?? '');
        setOdometer(log.odometer != null ? String(log.odometer) : '');
        setFuelType(log.fuelType ?? vehicle?.fuelType ?? '');
        setLiters(String(log.liters));
        setPricePerUnit(
          log.pricePerLiter != null ? String(log.pricePerLiter) : '',
        );
        setTotalCost(log.cost.toFixed(2));
        setStation(log.station ?? '');
        setIsFullTank(log.fullTank);
        setChargeMode(plugin && log.fuelType === 'Electric');
      }
    }
    load();
    return () => {
      active = false;
    };
  }, [db, editingId, params.vehicleId]);

  function applyChange(field: SyncedField, text: string) {
    let derivedField: SyncedField = field === 'price' ? derived : 'cost';
    if (field === 'cost') {
      derivedField = 'liters';
    }
    const trio: Record<SyncedField, string> = {
      liters,
      price: pricePerUnit,
      cost: totalCost,
      [field]: text,
    };
    const l = parseNum(trio.liters);
    const p = parseNum(trio.price);
    const c = parseNum(trio.cost);
    const next: Record<SyncedField, string> = { ...trio };
    if (derivedField === 'cost' && l != null && l > 0 && p != null && p > 0) {
      next.cost = fmt2(l * p);
    } else if (
      derivedField === 'liters' &&
      c != null &&
      c > 0 &&
      p != null &&
      p > 0
    ) {
      next.liters = fmt2(c / p);
    }
    if (derivedField !== derived) {
      setDerived(derivedField);
    }
    setLiters(next.liters);
    setPricePerUnit(next.price);
    setTotalCost(next.cost);
  }

  async function handleSave() {
    if (vehicleId == null) {
      Alert.alert('No vehicle', 'Create a vehicle in the Garage first.');
      return;
    }

    const litersValue = parseNum(liters);
    const priceValue = parseNum(pricePerUnit);
    const costValue = parseNum(totalCost);

    const cleanDate = date.trim();
    const cleanTime = time.trim() === '' ? null : time.trim();
    const next: FieldErrors = {};
    if (!isValidISODate(date)) {
      next.date = 'Use the format YYYY-MM-DD.';
    } else if (editingId == null && lastDate != null && cleanDate < lastDate) {
      next.date = `Must not be before the last record's date (${lastDate}).`;
    }
    if (time.trim() !== '' && !isValidTime(time)) {
      next.time = 'Use the format HH:MM.';
    }

    const odometerValue = odometer.trim() === '' ? null : Number(odometer);
    if (odometerValue == null || Number.isNaN(odometerValue)) {
      next.odometer = 'Odometer is required.';
    } else if (
      editingId == null &&
      lastOdometer != null &&
      odometerValue <= lastOdometer
    ) {
      next.odometer = `Must be greater than the last recorded value (${formatKm(lastOdometer, odometerUnit)}).`;
    }

    if (
      Object.keys(next).length === 0 &&
      editingId != null &&
      odometerValue != null
    ) {
      const neighbors = await getFuelLogNeighbors(
        db,
        vehicleId,
        cleanDate,
        cleanTime,
        editingId,
      );
      if (neighbors.clash) {
        next.date =
          `Another fuel record already exists on ${neighbors.clash.date}` +
          (neighbors.clash.time ? ` at ${neighbors.clash.time}` : '') +
          '. Change the date or time.';
      } else {
        if (
          neighbors.prev?.odometer != null &&
          odometerValue <= neighbors.prev.odometer
        ) {
          next.odometer =
            `Odometer conflicts with the previous reading (${formatKm(neighbors.prev.odometer, odometerUnit)} on ${neighbors.prev.date}` +
            (neighbors.prev.time ? ` at ${neighbors.prev.time}` : '') +
            '). Enter a greater value or fix the date/time.';
        }
        if (
          neighbors.next?.odometer != null &&
          odometerValue >= neighbors.next.odometer
        ) {
          next.odometer =
            `Odometer conflicts with the next reading (${formatKm(neighbors.next.odometer, odometerUnit)} on ${neighbors.next.date}` +
            (neighbors.next.time ? ` at ${neighbors.next.time}` : '') +
            '). Enter a smaller value or fix the date/time.';
        }
      }
    }

    if (!charge) {
      if (priceValue == null || priceValue <= 0) {
        next.price = 'Enter a price per liter greater than 0.';
      }
      if (litersValue == null || litersValue <= 0) {
        next.liters = 'Enter an amount of liters greater than 0.';
      }
    }
    if (charge) {
      if (costValue == null || costValue <= 0) {
        next.cost = 'Enter a charging cost greater than 0.';
      }
    } else if (costValue != null && costValue <= 0) {
      next.cost = 'Total cost must be greater than 0.';
    }

    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    let litersFinal: number | null =
      litersValue != null ? toBaseLiters(litersValue) : null;
    let priceFinal: number | null =
      priceValue != null ? toPricePerBaseLiter(priceValue) : null;
    let costFinal: number | null = costValue;
    if (derived === 'cost' && priceFinal != null && litersFinal != null) {
      costFinal = litersFinal * priceFinal;
    } else if (
      derived === 'liters' &&
      priceFinal != null &&
      costFinal != null
    ) {
      litersFinal = costFinal / priceFinal;
    }

    setSaving(true);
    try {
      const input = {
        vehicleId,
        date: date.trim(),
        time: time.trim() === '' ? null : time.trim(),
        odometer: odometerValue,
        fuelType: charge
          ? 'Electric'
          : fuelType.trim() === ''
            ? null
            : fuelType.trim(),
        liters: charge ? 0 : litersFinal ?? 0,
        cost: charge ? costValue ?? 0 : costFinal ?? 0,
        pricePerLiter: charge ? null : priceFinal,
        fullTank: charge ? false : isFullTank,
        station: station.trim() === '' ? null : station.trim(),
        notes: null,
      };
      if (editingId) {
        await updateFuelLog(db, editingId, input);
      } else {
        await createFuelLog(db, input);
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
          {editingId ? 'Edit Fuel Log' : 'New Fuel Log'}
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
          <View className="flex-row gap-3">
            <View className="flex-1">
              <DateField
                label="Date"
                value={date}
                onChange={setDate}
                error={errors.date}
                hint={
                  lastDate != null
                    ? `Last record: ${lastDate} (must be on/after)`
                    : undefined
                }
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
          {vehicleFuelType?.startsWith('Hybrid') ? (
            plugIn ? (
              <View className="gap-1.5">
                <Text className="font-sans-medium text-sm text-foreground">
                  Fill-up or charging
                </Text>
                <View className="flex-row flex-wrap gap-2">
                  {['Fuel fill-up', 'Electric charge'].map((option) => {
                    const active =
                      (option === 'Electric charge') === charge;
                    return (
                      <Pressable
                        key={option}
                        accessibilityRole="radio"
                        accessibilityState={{ selected: active }}
                        onPress={() => {
                          const charging = option === 'Electric charge';
                          setChargeMode(charging);
                          setFuelType(charging ? 'Electric' : baseFuel);
                        }}
                        className={`rounded-full border px-3 py-1.5 ${
                          active
                            ? 'border-brand bg-brand'
                            : 'border-border bg-card'
                        }`}
                      >
                        <Text
                          className={`text-sm ${
                            active
                              ? 'font-sans-semibold text-on-brand'
                              : 'font-sans text-foreground'
                          }`}
                        >
                          {option}
                        </Text>
                      </Pressable>
                    );
                  })}
                </View>
              </View>
            ) : (
              <View className="gap-1.5">
                <Text className="font-sans-medium text-sm text-foreground">
                  Fuel
                </Text>
                <View className="flex-row flex-wrap gap-2">
                  {HYBRID_FUEL_OPTIONS.map((option) => {
                    const active =
                      option === fuelType ||
                      (fuelType === '' && option === vehicleFuelType);
                    return (
                      <Pressable
                        key={option}
                        accessibilityRole="radio"
                        accessibilityState={{ selected: active }}
                        onPress={() => setFuelType(active ? '' : option)}
                        className={`rounded-full border px-3 py-1.5 ${
                          active
                            ? 'border-brand bg-brand'
                            : 'border-border bg-card'
                        }`}
                      >
                        <Text
                          className={`text-sm ${
                            active
                              ? 'font-sans-semibold text-on-brand'
                              : 'font-sans text-foreground'
                          }`}
                        >
                          {option}
                        </Text>
                      </Pressable>
                    );
                  })}
                </View>
              </View>
            )
          ) : null}
          <FormField
            label={`Odometer (${odometerUnitSuffix(odometerUnit)})`}
            value={odometer}
            onChangeText={setOdometer}
            placeholder="e.g. 45000"
            keyboardType="number-pad"
            error={errors.odometer}
            hint={
              lastOdometer != null
                ? `Last recorded: ${formatKm(lastOdometer, odometerUnit)} (must be greater)`
                : undefined
            }
            mono
          />
          {!charge ? (
            <>
              <FormField
                label={`Amount (${fillUnitSuffix()})`}
                value={liters}
                onChangeText={(t) => applyChange('liters', t)}
                placeholder="e.g. 42.5"
                keyboardType="decimal-pad"
                error={errors.liters}
                mono
              />
              <FormField
                label={`Price per ${fillUnitSuffix()}`}
                value={pricePerUnit}
                onChangeText={(t) => applyChange('price', t)}
                placeholder="e.g. 1.85"
                keyboardType="decimal-pad"
                error={errors.price}
                hint={`Required — amount in ${fillUnitSuffix()} and total cost are computed from it`}
                mono
              />
            </>
          ) : null}
          <FormField
            label={charge ? 'Charging cost' : 'Total cost'}
            value={totalCost}
            onChangeText={(t) => applyChange('cost', t)}
            placeholder={charge ? 'e.g. 12.50' : 'e.g. 78.50'}
            keyboardType="decimal-pad"
            error={errors.cost}
            hint={
              charge
                ? 'Electricity cost — required'
                : 'Calculated from liters and price — enter it to calculate liters'
            }
            mono
          />
          <FormField
            label="Station name"
            value={station}
            onChangeText={setStation}
            placeholder="e.g. Shell"
            autoCapitalize="words"
          />
          {!charge ? (
            <View className="flex-row items-center justify-between rounded-2xl border border-border bg-card px-4 py-3">
              <Text className="font-sans text-base text-foreground">Full tank</Text>
              <Switch
                value={isFullTank}
                onValueChange={setIsFullTank}
                trackColor={{ false: palette.border, true: palette.brand }}
                thumbColor={palette.foreground}
              />
            </View>
          ) : null}
          <Pressable
            accessibilityRole="button"
            onPress={handleSave}
            disabled={saving}
            className="items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {saving ? 'Saving…' : editingId ? 'Save changes' : 'Add fuel log'}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
