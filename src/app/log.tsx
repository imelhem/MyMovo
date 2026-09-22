import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useEffect, useState } from 'react';
import {
  Alert,
  KeyboardAvoidingView,
  Platform,
  Pressable,
  ScrollView,
  Switch,
  Text,
  TextInput,
  View,
} from 'react-native';

import { DateField } from '@/components/date-field';
import { FormField } from '@/components/form-field';
import { TimeField } from '@/components/time-field';
import {
  SegmentControl,
  type SegmentValue,
} from '@/components/segment-control';
import { VehicleSelector } from '@/components/vehicle-selector';
import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import { createExpense } from '@/db/expenses';
import {
  createFuelLog,
  getLatestFuelLog,
} from '@/db/fuelLogs';
import { displayName, getVehicles, hybridBaseFuel, HYBRID_FUEL_OPTIONS, getLatestOdometerReading, type Vehicle } from '@/db/vehicles';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import { isValidISODate, nowTime, todayISO } from '@/utils/date';
import {
  fillUnitSuffix,
  formatKm,
  formatMoney,
  odometerUnitSuffix,
  toBaseLiters,
  toPricePerBaseLiter,
} from '@/utils/format';

const CATEGORIES = [
  'Fuel',
  'Maintenance',
  'Tolls',
  'Parking',
  'Insurance',
  'Cleaning',
  'Other',
];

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

export default function LogScreen() {
  const { palette } = useAppTheme();
  useSettingsSnapshot();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{ segment?: string; vehicleId?: string }>();

  const [segment, setSegment] = useState<SegmentValue>(
    params.segment === 'expense' ? 'expenses' : 'fuel',
  );
  const lockedVehicleId =
    params.vehicleId != null && params.vehicleId !== ''
      ? Number(params.vehicleId)
      : null;
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [vehicle, setVehicle] = useState<Vehicle | null>(null);

  const [date, setDate] = useState(todayISO());
  const [time, setTime] = useState(nowTime());
  const [odometer, setOdometer] = useState('');
  const [fuelType, setFuelType] = useState('');
  const [liters, setLiters] = useState('');
  const [pricePerUnit, setPricePerUnit] = useState('');
  const [station, setStation] = useState('');
  const [isFullTank, setIsFullTank] = useState(false);
  const [chargeMode, setChargeMode] = useState(false);
  const [lastOdometer, setLastOdometer] = useState<number | null>(null);
  const [lastDate, setLastDate] = useState<string | null>(null);
  const [totalCost, setTotalCost] = useState('');
  const [derived, setDerived] = useState<SyncedField>('cost');

  const [category, setCategory] = useState('');
  const [description, setDescription] = useState('');
  const [amount, setAmount] = useState('');
  const [expenseDiscount, setExpenseDiscount] = useState('');
  const [expenseOdometer, setExpenseOdometer] = useState('');

  const [errors, setErrors] = useState<Record<string, string>>({});
  const [saving, setSaving] = useState(false);

  const vehicleId = vehicle?.id ?? null;

  useEffect(() => {
    if (vehicleId != null) {
      void setLastVehicleId(db, vehicleId);
    }
  }, [db, vehicleId]);

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const list = await getVehicles(db);
        if (!active) return;
        setVehicles(list);
        const lastId = await getLastVehicleId(db);
        if (!active) return;
        const target =
          (lockedVehicleId != null
            ? list.find((v) => v.id === lockedVehicleId)
            : null) ??
          (lastId != null ? list.find((v) => v.id === lastId) : null) ??
          list[0] ??
          null;
        setVehicle((prev) =>
          prev != null && list.some((v) => v.id === prev.id) ? prev : target,
        );
      }
      load();
      return () => {
        active = false;
      };
    }, [db, lockedVehicleId]),
  );

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        if (segment !== 'fuel' || vehicleId == null) return;
        const latest = await getLatestFuelLog(db, vehicleId);
        if (!active) return;
        setLastOdometer(await getLatestOdometerReading(db, vehicleId));
        setLastDate(latest?.date ?? null);
        if (latest?.pricePerLiter != null) {
          setPricePerUnit(String(latest.pricePerLiter));
        }
        if (vehicle?.fuelType) {
          setFuelType(
            vehicle.fuelType.startsWith('Hybrid')
              ? hybridBaseFuel(vehicle.fuelType)
              : vehicle.fuelType,
          );
        }
        setChargeMode(false);
      }
      load();
      return () => {
        active = false;
      };
    }, [db, segment, vehicleId, vehicle]),
  );

  function selectVehicle(id: number) {
    setVehicle(vehicles.find((v) => v.id === id) ?? null);
    void setLastVehicleId(db, id);
  }

  const plugIn =
    (vehicle?.fuelType?.startsWith('Hybrid') ?? false) &&
    vehicle?.isPluginHybrid === true;
  const baseFuel = hybridBaseFuel(vehicle?.fuelType ?? null);
  const charge = plugIn && chargeMode;

  const litersValue = parseNum(liters);
  const priceValue = parseNum(pricePerUnit);
  const costValue = parseNum(totalCost);
  const amountValue = parseFloat(amount);
  const totalCostNumber = costValue ?? 0;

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

  async function saveFuel() {
    if (vehicleId == null) {
      Alert.alert('No vehicle', 'Create a vehicle in the Garage first.');
      return;
    }
    const next: Record<string, string> = {};
    if (!isValidISODate(date)) {
      next.date = 'Use the format YYYY-MM-DD.';
    } else if (lastDate != null && date.trim() < lastDate) {
      next.date = `Must not be before the last record's date (${lastDate}).`;
    }
    const odometerValue = odometer.trim() === '' ? null : Number(odometer);
    if (odometerValue == null || Number.isNaN(odometerValue)) {
      next.odometer = 'Odometer is required.';
    } else if (lastOdometer != null && odometerValue <= lastOdometer) {
      next.odometer = `Must be greater than the last recorded value (${formatKm(lastOdometer, vehicle?.odometerUnit)}).`;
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
    if (Object.keys(next).length > 0) return;

    let litersFinal: number | null = litersValue;
    let priceFinal: number | null = priceValue;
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
      await createFuelLog(db, {
        vehicleId,
        date: date.trim(),
        time: time.trim() === '' ? null : time.trim(),
        odometer: odometerValue,
        fuelType: charge
          ? 'Electric'
          : fuelType.trim() === ''
            ? null
            : fuelType.trim(),
        liters: charge
          ? 0
          : litersFinal != null
            ? toBaseLiters(litersFinal)
            : 0,
        cost: charge ? costValue ?? 0 : costFinal ?? 0,
        pricePerLiter: charge
          ? null
          : priceFinal != null
            ? toPricePerBaseLiter(priceFinal)
            : null,
        fullTank: charge ? false : isFullTank,
        station: station.trim() === '' ? null : station.trim(),
        notes: null,
      });
      router.back();
    } finally {
      setSaving(false);
    }
  }

  async function saveExpense() {
    if (vehicleId == null) {
      Alert.alert('No vehicle', 'Create a vehicle in the Garage first.');
      return;
    }
    const next: Record<string, string> = {};
    if (!isValidISODate(date)) {
      next.date = 'Use the format YYYY-MM-DD.';
    }
    if (category.trim() === '') {
      next.category = 'Category is required.';
    }
    if (Number.isNaN(amountValue) || amountValue <= 0) {
      next.amount = 'Enter an amount greater than 0.';
    }
    const expenseDiscountText = expenseDiscount.trim();
    const expenseDiscountValue =
      expenseDiscountText === '' ? 0 : Number(expenseDiscountText);
    if (
      expenseDiscountText !== '' &&
      (Number.isNaN(expenseDiscountValue) || expenseDiscountValue < 0)
    ) {
      next.expenseDiscount = 'Enter a valid discount.';
    } else if (expenseDiscountValue >= amountValue) {
      next.expenseDiscount = 'Discount cannot exceed the amount.';
    }
    const expenseOdometerText = expenseOdometer.trim();
    const expenseOdometerValue =
      expenseOdometerText === '' ? null : Number(expenseOdometerText);
    if (
      expenseOdometerValue != null &&
      (Number.isNaN(expenseOdometerValue) || expenseOdometerValue < 0)
    ) {
      next.expenseOdometer = 'Enter a valid odometer reading.';
    }

    setErrors(next);
    if (Object.keys(next).length > 0) return;

    setSaving(true);
    try {
      await createExpense(db, {
        vehicleId,
        date: date.trim(),
        time: time.trim() === '' ? null : time.trim(),
        title: null,
        category: category.trim(),
        categories: [category.trim()],
        items: [{ category: category.trim(), amount: amountValue }],
        description: description.trim() === '' ? null : description.trim(),
        amount: amountValue - expenseDiscountValue,
        discount: expenseDiscountValue,
        odometer: expenseOdometerValue,
        notes: null,
      });
      router.back();
    } finally {
      setSaving(false);
    }
  }

  function handleSave() {
    if (segment === 'fuel') {
      void saveFuel();
    } else {
      void saveExpense();
    }
  }

  return (
    <KeyboardAvoidingView
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      className="flex-1 bg-background"
    >
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <View className="flex-row items-center gap-2">
          <Pressable
            accessibilityRole="button"
            accessibilityLabel="Back"
            onPress={() => router.back()}
            hitSlop={8}
            className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
          >
            <Ionicons name="chevron-back" size={22} color={palette.foreground} />
          </Pressable>
          <Text className="font-sans-bold text-2xl text-foreground">Log</Text>
        </View>
      </View>

      <ScrollView
        keyboardShouldPersistTaps="handled"
        contentContainerStyle={{ paddingBottom: 32 }}
      >
        <View className="gap-4 p-4">
          <SegmentControl value={segment} onChange={setSegment} />
          {lockedVehicleId != null ? (
            <View className="flex-row items-center justify-between rounded-2xl border border-border bg-card px-4 py-3">
              <Text className="font-sans-medium text-sm text-foreground-muted">
                Vehicle
              </Text>
              <Text className="font-sans-semibold text-base text-foreground">
                {vehicle ? displayName(vehicle) : '—'}
              </Text>
            </View>
          ) : (
            <VehicleSelector
              vehicles={vehicles}
              selectedId={vehicleId}
              onSelect={selectVehicle}
            />
          )}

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
              />
            </View>
          </View>

          {segment === 'fuel' ? (
            <>
              {(vehicle?.fuelType?.startsWith('Hybrid') ?? false) ? (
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
                                : 'border-border bg-background-elevated'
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
                          (fuelType === '' && option === vehicle?.fuelType);
                        return (
                          <Pressable
                            key={option}
                            accessibilityRole="radio"
                            accessibilityState={{ selected: active }}
                            onPress={() => setFuelType(active ? '' : option)}
                            className={`rounded-full border px-3 py-1.5 ${
                              active
                                ? 'border-brand bg-brand'
                                : 'border-border bg-background-elevated'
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
                label={`Odometer (${odometerUnitSuffix(vehicle?.odometerUnit)})`}
                value={odometer}
                onChangeText={setOdometer}
                placeholder="e.g. 45000"
                keyboardType="number-pad"
                error={errors.odometer}
                hint={
                  lastOdometer != null
                    ? `Last recorded: ${formatKm(lastOdometer, vehicle?.odometerUnit)} (must be greater)`
                    : undefined
                }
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
                  />
                  <FormField
                    label={`Price per ${fillUnitSuffix()}`}
                    value={pricePerUnit}
                    onChangeText={(t) => applyChange('price', t)}
                    placeholder="e.g. 1.85"
                    keyboardType="decimal-pad"
                    error={errors.price}
                    hint="Required — liters and total cost are calculated from it"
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
                  <Text className="font-sans text-base text-foreground">
                    Full tank
                  </Text>
                  <Switch
                    value={isFullTank}
                    onValueChange={setIsFullTank}
                    trackColor={{ false: palette.border, true: palette.brand }}
                    thumbColor={palette.foreground}
                  />
                </View>
              ) : null}
            </>
          ) : (
            <>
              <View className="gap-1.5">
                <Text className="font-sans-medium text-sm text-foreground">
                  Category
                </Text>
                <View className="flex-row flex-wrap gap-2">
                  {CATEGORIES.map((option) => {
                    const active = option === category;
                    return (
                      <Pressable
                        key={option}
                        accessibilityRole="radio"
                        accessibilityState={{ selected: active }}
                        onPress={() => setCategory(option)}
                        className={`rounded-full border px-3 py-1.5 ${
                          active
                            ? 'border-brand bg-brand'
                            : 'border-border bg-background-elevated'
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
                <TextInput
                  value={category}
                  onChangeText={setCategory}
                  placeholder="Or type a custom category"
                  placeholderTextColor={palette.foregroundMuted}
                  autoCapitalize="words"
                  className={`rounded-2xl border bg-card px-4 py-3 font-sans text-base text-foreground ${
                    errors.category ? 'border-danger' : 'border-border'
                  }`}
                />
                {errors.category ? (
                  <Text className="font-sans text-xs text-danger">
                    {errors.category}
                  </Text>
                ) : null}
              </View>
              <FormField
                label="Description"
                value={description}
                onChangeText={setDescription}
                placeholder="e.g. Oil change"
                autoCapitalize="sentences"
              />
              <FormField
                label="Amount"
                value={amount}
                onChangeText={setAmount}
                placeholder="e.g. 25.50"
                keyboardType="decimal-pad"
                error={errors.amount}
              />
              <FormField
                label="Discount"
                value={expenseDiscount}
                onChangeText={setExpenseDiscount}
                placeholder="e.g. 5.00"
                keyboardType="decimal-pad"
                error={errors.expenseDiscount}
              />
              <FormField
                label="Odometer reading"
                value={expenseOdometer}
                onChangeText={setExpenseOdometer}
                placeholder="e.g. 45000"
                keyboardType="number-pad"
                error={errors.expenseOdometer}
                hint={
                  vehicle?.odometer != null
                    ? `Vehicle odometer: ${vehicle.odometer}`
                    : undefined
                }
              />
            </>
          )}

          {(segment === 'fuel' && totalCostNumber > 0) ||
          (segment === 'expenses' && !Number.isNaN(amountValue) && amountValue > 0) ? (
            <View className="flex-row items-center justify-between rounded-2xl border border-brand/40 bg-brand/10 p-4">
              <Text className="font-sans-medium text-sm text-foreground-muted">
                {segment === 'fuel' ? 'Total cost' : 'Amount'}
              </Text>
              <Text className="font-mono-bold text-2xl text-brand">
                {formatMoney(segment === 'fuel' ? totalCostNumber : amountValue)}
              </Text>
            </View>
          ) : null}

          <Pressable
            accessibilityRole="button"
            onPress={handleSave}
            disabled={saving}
            className="items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {saving ? 'Saving…' : 'Save log'}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}