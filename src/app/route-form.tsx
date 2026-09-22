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
import { getListItems, type ListItem } from '@/db/lists';
import { createRoute, getRouteById, updateRoute, type RouteType } from '@/db/routes';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import type { OdometerUnit } from '@/db/settings';
import {
  displayName,
  getPrimaryVehicle,
  getVehicles,
  type Vehicle,
} from '@/db/vehicles';
import { isValidISODate, isValidTime, nowTime, todayISO } from '@/utils/date';
import { formatKm, formatMoney, odometerUnitSuffix } from '@/utils/format';

type FieldErrors = {
  startDate?: string;
  startTime?: string;
  endDate?: string;
  endTime?: string;
  odometer?: string;
  datetime?: string;
  origin?: string;
  destination?: string;
  rate?: string;
  total?: string;
  cargoType?: string;
  freightValue?: string;
  installments?: string;
};

function parseNum(text: string): number | null {
  const trimmed = text.trim();
  if (trimmed === '') {
    return null;
  }
  const n = Number(trimmed);
  return Number.isFinite(n) ? n : null;
}

export default function RouteFormScreen() {
  const { palette } = useAppTheme();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{ id?: string; vehicleId?: string }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicleLabel, setVehicleLabel] = useState('');
  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const [vehicleOdometer, setVehicleOdometer] = useState(0);
  const [odometerUnit, setOdometerUnit] = useState<OdometerUnit | undefined>(
    undefined,
  );
  const [routeType, setRouteType] = useState<RouteType>('trip');
  const [originId, setOriginId] = useState<number | null>(null);
  const [startDate, setStartDate] = useState(todayISO());
  const [startTime, setStartTime] = useState(nowTime());
  const [startOdometer, setStartOdometer] = useState('');
  const [destId, setDestId] = useState<number | null>(null);
  const [endDate, setEndDate] = useState(todayISO());
  const [endTime, setEndTime] = useState(nowTime());
  const [endOdometer, setEndOdometer] = useState('');
  const [rate, setRate] = useState('');
  const [cargoType, setCargoType] = useState('');
  const [cargoItems, setCargoItems] = useState<ListItem[]>([]);
  const [contractor, setContractor] = useState('');
  const [unit, setUnit] = useState('');
  const [unitItems, setUnitItems] = useState<ListItem[]>([]);
  const [reasonItems, setReasonItems] = useState<ListItem[]>([]);
  const [amount, setAmount] = useState('');
  const [weight, setWeight] = useState('');
  const [volume, setVolume] = useState('');
  const [freightValue, setFreightValue] = useState('');
  const [installments, setInstallments] = useState('');
  const [driverId, setDriverId] = useState<number | null>(null);
  const [reason, setReason] = useState('');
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
    setVehicleOdometer(vehicle.odometer);
    setOdometerUnit(vehicle.odometerUnit);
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

      const [cargo, units, reasons] = await Promise.all([
        getListItems(db, 'cargo_type'),
        getListItems(db, 'unit'),
        getListItems(db, 'reason'),
      ]);
      if (!active) return;
      setCargoItems(cargo);
      setUnitItems(units);
      setReasonItems(reasons);

      if (editingId) {
        const route = await getRouteById(db, editingId);
        if (!active || !route) return;
        const recordVehicle = list.find((v) => v.id === route.vehicleId) ?? null;
        if (recordVehicle) {
          await applyVehicle(recordVehicle);
        }
        setRouteType(route.routeType);
        setOriginId(route.originPlaceId);
        setStartDate(route.startDate ?? todayISO());
        setStartTime(route.startTime ?? '');
        setStartOdometer(route.startOdometer != null ? String(route.startOdometer) : '');
        setDestId(route.destPlaceId);
        setEndDate(route.endDate ?? todayISO());
        setEndTime(route.endTime ?? '');
        setEndOdometer(route.endOdometer != null ? String(route.endOdometer) : '');
        setRate(
          route.total > 0 && route.distance > 0
            ? String(Math.round((route.total / route.distance) * 100) / 100)
            : '',
        );
        setCargoType(route.cargoType ?? '');
        setContractor(route.contractor ?? '');
        setUnit(route.unit ?? '');
        setAmount(route.amount > 0 ? String(route.amount) : '');
        setWeight(route.weight != null ? String(route.weight) : '');
        setVolume(route.volume != null ? String(route.volume) : '');
        setFreightValue(route.freightValue > 0 ? String(route.freightValue) : '');
        setInstallments(route.installments != null ? String(route.installments) : '');
        setDriverId(route.driverId);
        setReason(route.reason ?? '');
        setNotes(route.notes ?? '');
        setAttachments(parseAttachments(route.attachments));
      }
    }
    load();
    return () => {
      active = false;
    };
  }, [db, editingId, params.vehicleId]);

  const startOdo = parseNum(startOdometer);
  const endOdo = parseNum(endOdometer);
  const distance =
    startOdo != null && endOdo != null ? Math.max(0, endOdo - startOdo) : 0;
  const rateParsed = parseNum(rate);
  const tripTotal = distance * (rateParsed ?? 0);

  const cargoValueId =
    cargoItems.find((i) => i.name.toLowerCase() === cargoType.trim().toLowerCase())
      ?.id ?? null;
  const unitValueId =
    unitItems.find((i) => i.name.toLowerCase() === unit.trim().toLowerCase())
      ?.id ?? null;

  async function handleSave() {
    if (vehicleId == null) {
      Alert.alert('No vehicle', 'Create a vehicle in the Garage first.');
      return;
    }

    const next: FieldErrors = {};
    if (!isValidISODate(startDate)) {
      next.startDate = 'Use the format YYYY-MM-DD.';
    }
    if (startTime.trim() !== '' && !isValidTime(startTime)) {
      next.startTime = 'Use the format HH:MM.';
    }
    if (!isValidISODate(endDate)) {
      next.endDate = 'Use the format YYYY-MM-DD.';
    }
    if (endTime.trim() !== '' && !isValidTime(endTime)) {
      next.endTime = 'Use the format HH:MM.';
    }
    if (originId == null) {
      next.origin = 'Select the origin place.';
    }
    if (destId == null) {
      next.destination = 'Select the destination place.';
    }
    if (startOdo == null || startOdo < 0) {
      next.odometer = 'Enter a valid start odometer.';
    } else if (startOdo < vehicleOdometer) {
      next.odometer = `Must not be less than the car's current odometer (${formatKm(vehicleOdometer, odometerUnit)}).`;
    } else if (endOdo == null || endOdo < 0) {
      next.odometer = 'Enter a valid end odometer.';
    } else if (endOdo <= startOdo) {
      next.odometer = 'End odometer must be greater than start odometer.';
    }
    if (
      next.startDate == null &&
      next.endDate == null &&
      (startDate.trim() > endDate.trim() ||
        (startDate.trim() === endDate.trim() &&
          startTime.trim() !== '' &&
          endTime.trim() !== '' &&
          endTime.trim() < startTime.trim()))
    ) {
      next.datetime = 'End must not be before start.';
    }
    const rateParsed = parseNum(rate);
    const rateValue = rateParsed ?? 0;
    if (rate.trim() !== '' && (rateParsed == null || rateParsed < 0)) {
      next.rate = 'Enter a valid value per unit.';
    }
    const tripTotal = distance * rateValue;
    if (routeType === 'freight') {
      if (cargoType.trim() === '') {
        next.cargoType = 'Select a cargo type.';
      }
      const freightParsed = parseNum(freightValue);
      if (freightValue.trim() !== '' && (freightParsed == null || freightParsed < 0)) {
        next.freightValue = 'Enter a valid freight value.';
      }
      const instParsed =
        installments.trim() === '' ? null : Number(installments);
      if (
        instParsed != null &&
        (!Number.isInteger(instParsed) || instParsed <= 0)
      ) {
        next.installments = 'Enter a whole number of installments.';
      }
    }

    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    setSaving(true);
    try {
      const cleanReason = reason.trim();
      const input = {
        vehicleId,
        routeType,
        originPlaceId: originId,
        startDate: startDate.trim(),
        startTime: startTime.trim() === '' ? null : startTime.trim(),
        startOdometer: startOdo,
        destPlaceId: destId,
        endDate: endDate.trim(),
        endTime: endTime.trim() === '' ? null : endTime.trim(),
        endOdometer: endOdo,
        distance,
        total: tripTotal,
        cargoType: routeType === 'freight' && cargoType.trim() !== '' ? cargoType.trim() : null,
        contractor:
          routeType === 'freight' && contractor.trim() !== '' ? contractor.trim() : null,
        unit: routeType === 'freight' && unit.trim() !== '' ? unit.trim() : null,
        amount: routeType === 'freight' ? (parseNum(amount) ?? 0) : 0,
        weight: routeType === 'freight' ? parseNum(weight) : null,
        volume: routeType === 'freight' ? parseNum(volume) : null,
        freightValue: routeType === 'freight' ? (parseNum(freightValue) ?? 0) : 0,
        installments:
          routeType === 'freight' && installments.trim() !== ''
            ? Number(installments)
            : null,
        driverId,
        reason: cleanReason === '' ? null : cleanReason,
        notes: notes.trim() === '' ? null : notes.trim(),
        attachments: attachments.length > 0 ? JSON.stringify(attachments) : null,
      };
      if (editingId) {
        await updateRoute(db, editingId, input);
      } else {
        await createRoute(db, input);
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
          {editingId ? 'Edit Route' : 'New Route'}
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

          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              Route type
            </Text>
            <View className="flex-row gap-1 rounded-xl bg-background-elevated p-1">
              {(
                [
                  { key: 'trip', label: 'Trip' },
                  { key: 'freight', label: 'Freight' },
                ] as { key: RouteType; label: string }[]
              ).map((option) => {
                const active = option.key === routeType;
                return (
                  <Pressable
                    key={option.key}
                    accessibilityRole="tab"
                    accessibilityState={{ selected: active }}
                    onPress={() => setRouteType(option.key)}
                    className={`flex-1 rounded-lg py-2 ${active ? 'bg-brand' : ''}`}
                  >
                    <Text
                      className={`text-center text-sm ${
                        active
                          ? 'font-sans-semibold text-on-brand'
                          : 'font-sans text-foreground-muted'
                      }`}
                    >
                      {option.label}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </View>

          <ListSelectField
            label="Origin"
            listCategory="place"
            valueId={originId}
            onChange={setOriginId}
            placeholder="Select origin place"
            error={errors.origin}
          />
          <View className="flex-row gap-3">
            <View className="flex-1">
              <DateField
                label="Start date"
                value={startDate}
                onChange={setStartDate}
                error={errors.startDate}
              />
            </View>
            <View className="flex-1">
              <TimeField
                label="Start time"
                value={startTime}
                onChange={setStartTime}
                error={errors.startTime}
              />
            </View>
          </View>
          <FormField
            label={`Start odometer (${odometerUnitSuffix(odometerUnit)})`}
            value={startOdometer}
            onChangeText={setStartOdometer}
            placeholder="e.g. 45000"
            keyboardType="number-pad"
            error={errors.odometer}
            hint={`Car's current odometer: ${formatKm(vehicleOdometer, odometerUnit)} (start must not be less)`}
            mono
          />

          <ListSelectField
            label="Destination"
            listCategory="place"
            valueId={destId}
            onChange={setDestId}
            placeholder="Select destination place"
            error={errors.destination}
          />
          <View className="flex-row gap-3">
            <View className="flex-1">
              <DateField
                label="End date"
                value={endDate}
                onChange={setEndDate}
                error={errors.endDate}
              />
            </View>
            <View className="flex-1">
              <TimeField
                label="End time"
                value={endTime}
                onChange={setEndTime}
                error={errors.endTime}
              />
            </View>
          </View>
          <FormField
            label={`End odometer (${odometerUnitSuffix(odometerUnit)})`}
            value={endOdometer}
            onChangeText={setEndOdometer}
            placeholder="e.g. 45230"
            keyboardType="number-pad"
            error={errors.odometer}
            hint={
              distance > 0
                ? `Distance: ${distance.toLocaleString('en-US')} ${odometerUnitSuffix(odometerUnit)}`
                : undefined
            }
            mono
          />
          {errors.datetime ? (
            <Text className="font-sans text-xs text-danger">{errors.datetime}</Text>
          ) : null}

          {routeType === 'trip' ? (
            <>
              <FormField
                label={`Value per ${odometerUnitSuffix(odometerUnit)}`}
                value={rate}
                onChangeText={setRate}
                placeholder="e.g. 0.50"
                keyboardType="decimal-pad"
                error={errors.rate}
                mono
              />
              <View className="flex-row items-center justify-between rounded-2xl border border-brand/40 bg-brand/10 p-4">
                <Text className="font-sans-medium text-sm text-foreground-muted">
                  Total
                </Text>
                <Text className="font-mono-bold text-2xl text-brand">
                  {formatMoney(tripTotal)}
                </Text>
              </View>
            </>
          ) : (
            <>
              <ListSelectField
                label="Cargo type"
                listCategory="cargo_type"
                valueId={cargoValueId}
                onChange={(id) =>
                  setCargoType(cargoItems.find((i) => i.id === id)?.name ?? '')
                }
                placeholder="Select cargo type"
                error={errors.cargoType}
              />
              <FormField
                label="Contractor"
                value={contractor}
                onChangeText={setContractor}
                placeholder="e.g. ABC Logistics"
                autoCapitalize="words"
              />
              <ListSelectField
                label="Unit"
                listCategory="unit"
                valueId={unitValueId}
                onChange={(id) =>
                  setUnit(unitItems.find((i) => i.id === id)?.name ?? '')
                }
                placeholder="Select unit"
              />
              <View className="flex-row gap-3">
                <View className="flex-1">
                  <FormField
                    label="Amount"
                    value={amount}
                    onChangeText={setAmount}
                    placeholder="e.g. 12"
                    keyboardType="decimal-pad"
                    mono
                  />
                </View>
                <View className="flex-1">
                  <FormField
                    label="Weight"
                    value={weight}
                    onChangeText={setWeight}
                    placeholder="e.g. 1500"
                    keyboardType="decimal-pad"
                    mono
                  />
                </View>
                <View className="flex-1">
                  <FormField
                    label="Volume"
                    value={volume}
                    onChangeText={setVolume}
                    placeholder="e.g. 8"
                    keyboardType="decimal-pad"
                    mono
                  />
                </View>
              </View>
              <FormField
                label="Freight value"
                value={freightValue}
                onChangeText={setFreightValue}
                placeholder="e.g. 300.00"
                keyboardType="decimal-pad"
                error={errors.freightValue}
                mono
              />
              <FormField
                label="Installments (empty = full payment)"
                value={installments}
                onChangeText={setInstallments}
                placeholder="e.g. 3"
                keyboardType="number-pad"
                error={errors.installments}
                mono
              />
            </>
          )}

          <ListSelectField
            label="Driver"
            listCategory="driver"
            valueId={driverId}
            onChange={setDriverId}
            placeholder="Select driver"
          />
          <ListSelectField
            label="Reason"
            listCategory="reason"
            valueId={
              reasonItems.find(
                (i) => i.name.toLowerCase() === reason.trim().toLowerCase(),
              )?.id ?? null
            }
            onChange={(id) =>
              setReason(reasonItems.find((i) => i.id === id)?.name ?? '')
            }
            placeholder="Select reason"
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
              {saving ? 'Saving…' : editingId ? 'Save changes' : 'Add route'}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
