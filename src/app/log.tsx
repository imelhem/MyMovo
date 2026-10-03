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
import { createFuelLog, getLatestFuelLog } from '@/db/fuelLogs';
import {
  displayName,
  getVehicles,
  hybridBaseFuel,
  HYBRID_FUEL_OPTIONS,
  getLatestOdometerReading,
  type Vehicle,
} from '@/db/vehicles';
import {
  getLastVehicleId,
  getSettingsSnapshot,
  setLastVehicleId,
} from '@/db/settings';
import { isValidISODate, nowTime, todayISO } from '@/utils/date';
import {
  fillUnitSuffix,
  formatKm,
  formatMoney,
  odometerUnitSuffix,
  toBaseLiters,
  convertPricePerFillUnit,
  formatFillAmount,
  toPricePerBaseLiter,
  fuelTypeLabel,
} from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';

const CATEGORY_KEYS = [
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
  const { t, isRTL } = useAppTranslation();
  useSettingsSnapshot();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{
    segment?: string;
    vehicleId?: string;
  }>();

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
        setVehicle(target);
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
        if (vehicle?.fuelType === 'Electric') {
          router.replace({
            pathname: '/fuel-log-form',
            params: { vehicleId: String(vehicleId) },
          });
          return;
        }
        const latest = await getLatestFuelLog(db, vehicleId);
        if (!active) return;
        const reading = await getLatestOdometerReading(db, vehicleId);
        if (!active) return;
        setLastOdometer(reading);
        if (reading != null) {
          setOdometer((prev) => (prev === '' ? String(reading + 1) : prev));
        }
        setLastDate(latest?.date ?? null);
        if (latest?.pricePerLiter != null) {
          // Stored value is $/litre; this field is $/fill-unit. Convert, and
          // keep full precision so a save cannot re-truncate it.
          setPricePerUnit(
            formatFillAmount(convertPricePerFillUnit(latest.pricePerLiter)),
          );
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
    }, [db, segment, vehicleId, vehicle, router]),
  );

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        if (segment !== 'expenses' || vehicleId == null) return;
        const reading = await getLatestOdometerReading(db, vehicleId);
        if (!active || reading == null) return;
        setExpenseOdometer((prev) =>
          prev === '' ? String(reading + 1) : prev,
        );
      }
      load();
      return () => {
        active = false;
      };
    }, [db, segment, vehicleId]),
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
      Alert.alert(
        t('maintenance.noVehicle'),
        t('maintenance.createVehicleFirst'),
      );
      return;
    }
    const next: Record<string, string> = {};
    if (!isValidISODate(date)) {
      next.date = t('common.validation.invalidDate');
    } else if (lastDate != null && date.trim() < lastDate) {
      next.date = t('maintenance.fuelForm.dateBeforeLast', { date: lastDate });
    }
    const odometerValue = odometer.trim() === '' ? null : Number(odometer);
    if (odometerValue == null || Number.isNaN(odometerValue)) {
      next.odometer = t('maintenance.fuelForm.odometerRequired');
    } else if (lastOdometer != null && odometerValue <= lastOdometer) {
      next.odometer = t('maintenance.fuelForm.odometerGreater', {
        value: formatKm(lastOdometer, vehicle?.odometerUnit),
      });
    }
    if (!charge) {
      if (priceValue == null || priceValue <= 0) {
        next.price = t('maintenance.fuelForm.priceRequired');
      }
      if (litersValue == null || litersValue <= 0) {
        next.liters = t('maintenance.fuelForm.amountLitersGreater');
      }
    }
    if (charge) {
      if (costValue == null || costValue <= 0) {
        next.cost = t('maintenance.fuelForm.chargingCostRequired');
      }
    } else if (costValue != null && costValue <= 0) {
      next.cost = t('maintenance.quickLog.totalMustBeGreater');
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
        cost: charge ? (costValue ?? 0) : (costFinal ?? 0),
        pricePerLiter: charge
          ? null
          : priceFinal != null
            ? toPricePerBaseLiter(priceFinal)
            : null,
        fullTank: charge ? false : isFullTank,
        station: station.trim() === '' ? null : station.trim(),
        notes: null,
        // Repair metadata — see src/db/fuelLogs.ts.
        fillUnitAtWrite: charge ? null : getSettingsSnapshot().fillUnit,
        conversionVersion: 1,
        updatedAt: new Date().toISOString(),
      });
      router.back();
    } finally {
      setSaving(false);
    }
  }

  async function saveExpense() {
    if (vehicleId == null) {
      Alert.alert(
        t('maintenance.noVehicle'),
        t('maintenance.createVehicleFirst'),
      );
      return;
    }
    const next: Record<string, string> = {};
    if (!isValidISODate(date)) {
      next.date = t('common.validation.invalidDate');
    }
    if (category.trim() === '') {
      next.category = t('maintenance.quickLog.categoryRequired');
    }
    if (Number.isNaN(amountValue) || amountValue <= 0) {
      next.amount = t('maintenance.quickLog.amountGreater');
    }
    const expenseDiscountText = expenseDiscount.trim();
    const expenseDiscountValue =
      expenseDiscountText === '' ? 0 : Number(expenseDiscountText);
    if (
      expenseDiscountText !== '' &&
      (Number.isNaN(expenseDiscountValue) || expenseDiscountValue < 0)
    ) {
      next.expenseDiscount = t('common.validation.invalidDiscount');
    } else if (expenseDiscountValue >= amountValue) {
      next.expenseDiscount = t('maintenance.quickLog.discountExceedsAmount');
    }
    const expenseOdometerText = expenseOdometer.trim();
    const expenseOdometerValue =
      expenseOdometerText === '' ? null : Number(expenseOdometerText);
    if (
      expenseOdometerValue != null &&
      (Number.isNaN(expenseOdometerValue) || expenseOdometerValue < 0)
    ) {
      next.expenseOdometer = t('common.validation.invalidOdometer');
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
            accessibilityLabel={t('common.back')}
            onPress={() => router.back()}
            hitSlop={8}
            className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
          >
            <Ionicons
              name={isRTL ? 'chevron-forward' : 'chevron-back'}
              size={22}
              color={palette.foreground}
            />
          </Pressable>
          <Text className="font-sans-bold text-2xl text-foreground">
            {t('maintenance.quickLog.title')}
          </Text>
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
                {t('maintenance.quickLog.vehicle')}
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
              />
            </View>
          </View>

          {segment === 'fuel' ? (
            <>
              {(vehicle?.fuelType?.startsWith('Hybrid') ?? false) ? (
                plugIn ? (
                  <View className="gap-1.5">
                    <Text className="font-sans-medium text-sm text-foreground">
                      {t('maintenance.fuelForm.mode')}
                    </Text>
                    <View className="flex-row flex-wrap gap-2">
                      {['Fuel fill-up', 'Electric charge'].map((option) => {
                        const active =
                          (option === 'Electric charge') === charge;
                        const optionLabel =
                          option === 'Electric charge'
                            ? t('maintenance.fuelForm.electricCharge')
                            : t('maintenance.fuelForm.fuelFillup');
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
                              {optionLabel}
                            </Text>
                          </Pressable>
                        );
                      })}
                    </View>
                  </View>
                ) : (
                  <View className="gap-1.5">
                    <Text className="font-sans-medium text-sm text-foreground">
                      {t('maintenance.fuelForm.fuel')}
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
                              {fuelTypeLabel(option)}
                            </Text>
                          </Pressable>
                        );
                      })}
                    </View>
                  </View>
                )
              ) : null}
              <FormField
                label={t('maintenance.fuelForm.odometerWithUnit', {
                  unit: odometerUnitSuffix(vehicle?.odometerUnit),
                })}
                value={odometer}
                onChangeText={setOdometer}
                placeholder="e.g. 45000"
                keyboardType="number-pad"
                error={errors.odometer}
                hint={
                  lastOdometer != null
                    ? t('maintenance.fuelForm.lastRecorded', {
                        value: formatKm(lastOdometer, vehicle?.odometerUnit),
                      })
                    : undefined
                }
              />
              {!charge ? (
                <>
                  <FormField
                    label={t('maintenance.fuelForm.amountWithUnit', {
                      unit: fillUnitSuffix(),
                    })}
                    value={liters}
                    onChangeText={(text) => applyChange('liters', text)}
                    placeholder="e.g. 42.5"
                    keyboardType="decimal-pad"
                    error={errors.liters}
                  />
                  <FormField
                    label={t('maintenance.fuelForm.pricePerUnitLabel', {
                      unit: fillUnitSuffix(),
                    })}
                    value={pricePerUnit}
                    onChangeText={(text) => applyChange('price', text)}
                    placeholder="e.g. 1.85"
                    keyboardType="decimal-pad"
                    error={errors.price}
                    hint={t('maintenance.quickLog.priceHint')}
                  />
                </>
              ) : null}
              <FormField
                label={
                  charge
                    ? t('maintenance.fuelForm.chargingCost')
                    : t('maintenance.fuelForm.totalCost')
                }
                value={totalCost}
                onChangeText={(text) => applyChange('cost', text)}
                placeholder={charge ? 'e.g. 12.50' : 'e.g. 78.50'}
                keyboardType="decimal-pad"
                error={errors.cost}
                hint={
                  charge
                    ? t('maintenance.fuelForm.chargingCostHint')
                    : t('maintenance.fuelForm.calculatedHint')
                }
              />
              <FormField
                label={t('maintenance.fuelForm.stationName')}
                value={station}
                onChangeText={setStation}
                placeholder={t('maintenance.fuelForm.stationPlaceholder')}
                autoCapitalize="words"
              />
              {!charge ? (
                <View className="flex-row items-center justify-between rounded-2xl border border-border bg-card px-4 py-3">
                  <Text className="font-sans text-base text-foreground">
                    {t('maintenance.fuelForm.fullTank')}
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
                  {t('maintenance.quickLog.category')}
                </Text>
                <View className="flex-row flex-wrap gap-2">
                  {CATEGORY_KEYS.map((option) => {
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
                          {t(`maintenance.quickLog.categories.${option}`, {
                            defaultValue: option,
                          })}
                        </Text>
                      </Pressable>
                    );
                  })}
                </View>
                <TextInput
                  value={category}
                  onChangeText={setCategory}
                  placeholder={t('maintenance.quickLog.customCategory')}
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
                label={t('maintenance.quickLog.description')}
                value={description}
                onChangeText={setDescription}
                placeholder={t('maintenance.quickLog.descriptionPlaceholder')}
                autoCapitalize="sentences"
              />
              <FormField
                label={t('maintenance.quickLog.amount')}
                value={amount}
                onChangeText={setAmount}
                placeholder={t('maintenance.quickLog.amountPlaceholder')}
                keyboardType="decimal-pad"
                error={errors.amount}
              />
              <FormField
                label={t('maintenance.quickLog.discount')}
                value={expenseDiscount}
                onChangeText={setExpenseDiscount}
                placeholder={t('maintenance.expenseForm.discountPlaceholder')}
                keyboardType="decimal-pad"
                error={errors.expenseDiscount}
              />
              <FormField
                label={t('maintenance.quickLog.odometer')}
                value={expenseOdometer}
                onChangeText={setExpenseOdometer}
                placeholder={t('maintenance.expenseForm.odometerPlaceholder')}
                keyboardType="number-pad"
                error={errors.expenseOdometer}
                hint={
                  vehicle?.odometer != null
                    ? t('maintenance.quickLog.vehicleOdometer', {
                        value: vehicle.odometer,
                      })
                    : undefined
                }
              />
            </>
          )}

          {(segment === 'fuel' && totalCostNumber > 0) ||
          (segment === 'expenses' &&
            !Number.isNaN(amountValue) &&
            amountValue > 0) ? (
            <View className="flex-row items-center justify-between rounded-2xl border border-brand/40 bg-brand/10 p-4">
              <Text className="font-sans-medium text-sm text-foreground-muted">
                {segment === 'fuel'
                  ? t('maintenance.quickLog.totalCost')
                  : t('maintenance.quickLog.amount')}
              </Text>
              <Text className="font-mono-bold text-2xl text-brand">
                {formatMoney(
                  segment === 'fuel' ? totalCostNumber : amountValue,
                )}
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
              {saving ? t('common.saving') : t('common.saveLog')}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
