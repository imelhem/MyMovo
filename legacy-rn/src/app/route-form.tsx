import { useInactiveVehicleGuard } from '@/hooks/useInactiveVehicleGuard';
import { useLogValidation } from '@/hooks/useLogValidation';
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
import {
  createRoute,
  getRouteById,
  updateRoute,
  type RouteType,
} from '@/db/routes';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import type { OdometerUnit } from '@/db/settings';
import { getPrimaryVehicle, getVehicles, type Vehicle } from '@/db/vehicles';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import { isValidISODate, isValidTime, nowTime, todayISO } from '@/utils/date';
import { formatKm, formatMoney, odometerUnitSuffix } from '@/utils/format';
import { formatInteger } from '@/i18n/formatting';
import { useAppTranslation } from '@/i18n/useAppTranslation';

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
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const { validateLog, validationDialog } = useLogValidation();
  const router = useRouter();
  const params = useLocalSearchParams<{ id?: string; vehicleId?: string }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const { ensureVehicleActive, inactiveVehicleDialog } =
    useInactiveVehicleGuard(vehicleId, !editingId);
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
  const [income, setIncome] = useState('');
  const [driverPay, setDriverPay] = useState('');
  const [reason, setReason] = useState('');
  const [notes, setNotes] = useState('');
  const [attachments, setAttachments] = useState<string[]>([]);
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);
  const [attachmentBusy, setAttachmentBusy] = useState(false);
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);

  async function applyVehicle(vehicle: Vehicle | null) {
    if (!vehicle) {
      return;
    }
    setVehicleId(vehicle.id);
    setVehicleOdometer(vehicle.odometer);
    setOdometerUnit(vehicle.odometerUnit);
    if (!editingId) {
      setStartOdometer(
        vehicle.odometer > 0 ? String(vehicle.odometer + 1) : '',
      );
      setEndOdometer('');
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
        const recordVehicle =
          list.find((v) => v.id === route.vehicleId) ?? null;
        if (recordVehicle) {
          await applyVehicle(recordVehicle);
        }
        setRouteType(route.routeType);
        setOriginId(route.originPlaceId);
        setStartDate(route.startDate ?? todayISO());
        setStartTime(route.startTime ?? '');
        setStartOdometer(
          route.startOdometer != null ? String(route.startOdometer) : '',
        );
        setDestId(route.destPlaceId);
        setEndDate(route.endDate ?? todayISO());
        setEndTime(route.endTime ?? '');
        setEndOdometer(
          route.endOdometer != null ? String(route.endOdometer) : '',
        );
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
        setFreightValue(
          route.freightValue > 0 ? String(route.freightValue) : '',
        );
        setInstallments(
          route.installments != null ? String(route.installments) : '',
        );
        setDriverId(route.driverId);
        setIncome(route.income > 0 ? String(route.income) : '');
        setDriverPay(route.driverPay > 0 ? String(route.driverPay) : '');
        setReason(route.reason ?? '');
        setNotes(route.notes ?? '');
        setAttachments(parseAttachments(route.attachments));
      }
    }
    load();

    return () => {
      active = false;
    };
    // applyVehicle initializes the draft once; vehicle changes are handled by the picker.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [db, editingId, params.vehicleId]);

  const startOdo = parseNum(startOdometer);
  const endOdo = parseNum(endOdometer);
  const distance =
    startOdo != null && endOdo != null ? Math.max(0, endOdo - startOdo) : 0;
  const rateParsed = parseNum(rate);
  const tripTotal = distance * (rateParsed ?? 0);
  const incomeValue = parseNum(income) ?? 0;
  const driverPayValue = parseNum(driverPay) ?? 0;
  const tripNet = incomeValue - driverPayValue;

  const cargoValueId =
    cargoItems.find(
      (i) => i.name.toLowerCase() === cargoType.trim().toLowerCase(),
    )?.id ?? null;
  const unitValueId =
    unitItems.find((i) => i.name.toLowerCase() === unit.trim().toLowerCase())
      ?.id ?? null;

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
    if (!isValidISODate(startDate)) {
      next.startDate = t('common.validation.invalidDate');
    }
    if (startTime.trim() !== '' && !isValidTime(startTime)) {
      next.startTime = t('common.validation.invalidTime');
    }
    if (!isValidISODate(endDate)) {
      next.endDate = t('common.validation.invalidDate');
    }
    if (endTime.trim() !== '' && !isValidTime(endTime)) {
      next.endTime = t('common.validation.invalidTime');
    }
    if (originId == null) {
      next.origin = t('maintenance.routeForm.selectOriginError');
    }
    if (destId == null) {
      next.destination = t('maintenance.routeForm.destinationRequired');
    }
    if (startOdo == null || startOdo < 0) {
      next.odometer = t('maintenance.routeForm.startOdoInvalid');
    } else if (endOdo == null || endOdo < 0) {
      next.odometer = t('maintenance.routeForm.endOdoInvalid');
    } else if (endOdo <= startOdo) {
      next.odometer = t('common.validation.endOdometerGreater');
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
      next.datetime = t('common.validation.endBeforeStart');
    }
    const rateParsed = parseNum(rate);
    const rateValue = rateParsed ?? 0;
    if (rate.trim() !== '' && (rateParsed == null || rateParsed < 0)) {
      next.rate = t('maintenance.routeForm.rateInvalid');
    }
    const tripTotal = distance * rateValue;
    if (routeType === 'freight') {
      if (cargoType.trim() === '') {
        next.cargoType = t('maintenance.routeForm.cargoRequired');
      }
      const freightParsed = parseNum(freightValue);
      if (
        freightValue.trim() !== '' &&
        (freightParsed == null || freightParsed < 0)
      ) {
        next.freightValue = t('maintenance.routeForm.freightInvalid');
      }
      const instParsed =
        installments.trim() === '' ? null : Number(installments);
      if (
        instParsed != null &&
        (!Number.isInteger(instParsed) || instParsed <= 0)
      ) {
        next.installments = t('maintenance.routeForm.installmentsInvalid');
      }
    }

    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    if (
      !(await validateLog({
        kind: 'route',
        numericValues: Object.fromEntries(
          Object.entries({
            income,
            driverPay,
            ...(routeType === 'freight'
              ? { amount, weight, volume, freightValue }
              : {}),
          }).map(([key, value]) => [key, value.trim() ? Number(value) : null]),
        ),
        vehicleId,
        id: editingId,
        date: startDate,
        time: startTime,
        endDate,
        endTime,
        category: routeType,
        amount: tripTotal,
        startOdometer: startOdo,
        odometer: endOdo,
        distance,
      }))
    )
      return;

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
        cargoType:
          routeType === 'freight' && cargoType.trim() !== ''
            ? cargoType.trim()
            : null,
        contractor:
          routeType === 'freight' && contractor.trim() !== ''
            ? contractor.trim()
            : null,
        unit:
          routeType === 'freight' && unit.trim() !== '' ? unit.trim() : null,
        amount: routeType === 'freight' ? (parseNum(amount) ?? 0) : 0,
        weight: routeType === 'freight' ? parseNum(weight) : null,
        volume: routeType === 'freight' ? parseNum(volume) : null,
        freightValue:
          routeType === 'freight' ? (parseNum(freightValue) ?? 0) : 0,
        installments:
          routeType === 'freight' && installments.trim() !== ''
            ? Number(installments)
            : null,
        driverId,
        income: incomeValue,
        driverPay: driverPayValue,
        reason: cleanReason === '' ? null : cleanReason,
        notes: notes.trim() === '' ? null : notes.trim(),
        attachments:
          attachments.length > 0 ? JSON.stringify(attachments) : null,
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
      {inactiveVehicleDialog}
      {validationDialog}
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-xl text-foreground">
          {editingId
            ? t('maintenance.routeForm.edit')
            : t('maintenance.routeForm.new')}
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

          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {t('maintenance.routeForm.routeType')}
            </Text>
            <View className="flex-row gap-1 rounded-xl bg-background-elevated p-1">
              {(
                [
                  { key: 'trip', labelKey: 'maintenance.routeForm.trip' },
                  {
                    key: 'freight',
                    labelKey: 'maintenance.routeForm.freight',
                  },
                ] as { key: RouteType; labelKey: string }[]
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
                      {t(option.labelKey)}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </View>

          <ListSelectField
            label={t('maintenance.routeForm.origin')}
            listCategory="place"
            valueId={originId}
            onChange={setOriginId}
            placeholder={t('maintenance.routeForm.selectOrigin')}
            error={errors.origin}
          />
          <View className="flex-row gap-3">
            <View className="flex-1">
              <DateField
                label={t('common.dateTime.startDate')}
                value={startDate}
                onChange={setStartDate}
                error={errors.startDate}
              />
            </View>
            <View className="flex-1">
              <TimeField
                label={t('common.dateTime.startTime')}
                value={startTime}
                onChange={setStartTime}
                error={errors.startTime}
              />
            </View>
          </View>
          <FormField
            label={t('maintenance.routeForm.startOdometer', {
              unit: odometerUnitSuffix(odometerUnit),
            })}
            value={startOdometer}
            onChangeText={setStartOdometer}
            placeholder="e.g. 45000"
            keyboardType="number-pad"
            error={errors.odometer}
            hint={t('maintenance.routeForm.startHint', {
              value: formatKm(vehicleOdometer, odometerUnit),
            })}
            mono
          />

          <ListSelectField
            label={t('maintenance.routeForm.destination')}
            listCategory="place"
            valueId={destId}
            onChange={setDestId}
            placeholder={t('maintenance.routeForm.selectDestination')}
            error={errors.destination}
          />
          <View className="flex-row gap-3">
            <View className="flex-1">
              <DateField
                label={t('common.dateTime.endDate')}
                value={endDate}
                onChange={setEndDate}
                error={errors.endDate}
              />
            </View>
            <View className="flex-1">
              <TimeField
                label={t('common.dateTime.endTime')}
                value={endTime}
                onChange={setEndTime}
                error={errors.endTime}
              />
            </View>
          </View>
          <FormField
            label={t('maintenance.routeForm.endOdometer', {
              unit: odometerUnitSuffix(odometerUnit),
            })}
            value={endOdometer}
            onChangeText={setEndOdometer}
            placeholder="e.g. 45230"
            keyboardType="number-pad"
            error={errors.odometer}
            hint={
              distance > 0
                ? t('maintenance.routeForm.distanceValue', {
                    value: formatInteger(distance),
                    unit: odometerUnitSuffix(odometerUnit),
                  })
                : undefined
            }
            mono
          />
          {errors.datetime ? (
            <Text className="font-sans text-xs text-danger">
              {errors.datetime}
            </Text>
          ) : null}

          {routeType === 'trip' ? (
            <>
              <FormField
                label={t('maintenance.routeForm.valuePer', {
                  unit: odometerUnitSuffix(odometerUnit),
                })}
                value={rate}
                onChangeText={setRate}
                placeholder="e.g. 0.50"
                keyboardType="decimal-pad"
                error={errors.rate}
                mono
              />
              <View className="flex-row items-center justify-between rounded-2xl border border-brand/40 bg-brand/10 p-4">
                <Text className="font-sans-medium text-sm text-foreground-muted">
                  {t('maintenance.routeForm.total')}
                </Text>
                <Text className="font-mono-bold text-2xl text-brand">
                  {formatMoney(tripTotal)}
                </Text>
              </View>
            </>
          ) : (
            <>
              <ListSelectField
                label={t('maintenance.routeForm.cargoType')}
                listCategory="cargo_type"
                valueId={cargoValueId}
                onChange={(_id, item) => {
                  setCargoType(item?.name ?? '');
                  if (item)
                    setCargoItems((current) =>
                      current.some((entry) => entry.id === item.id)
                        ? current
                        : [...current, item],
                    );
                }}
                placeholder={t('maintenance.routeForm.selectCargo')}
                error={errors.cargoType}
              />
              <FormField
                label={t('maintenance.routeForm.contractor')}
                value={contractor}
                onChangeText={setContractor}
                placeholder={t('maintenance.routeForm.contractorPlaceholder')}
                autoCapitalize="words"
              />
              <ListSelectField
                label={t('maintenance.routeForm.unit')}
                listCategory="unit"
                valueId={unitValueId}
                onChange={(_id, item) => {
                  setUnit(item?.name ?? '');
                  if (item)
                    setUnitItems((current) =>
                      current.some((entry) => entry.id === item.id)
                        ? current
                        : [...current, item],
                    );
                }}
                placeholder={t('maintenance.routeForm.selectUnit')}
              />
              <View className="flex-row gap-3">
                <View className="flex-1">
                  <FormField
                    label={t('maintenance.routeForm.amount')}
                    value={amount}
                    onChangeText={setAmount}
                    placeholder="e.g. 12"
                    keyboardType="decimal-pad"
                    mono
                  />
                </View>
                <View className="flex-1">
                  <FormField
                    label={t('maintenance.routeForm.weight')}
                    value={weight}
                    onChangeText={setWeight}
                    placeholder="e.g. 1500"
                    keyboardType="decimal-pad"
                    mono
                  />
                </View>
                <View className="flex-1">
                  <FormField
                    label={t('maintenance.routeForm.volume')}
                    value={volume}
                    onChangeText={setVolume}
                    placeholder="e.g. 8"
                    keyboardType="decimal-pad"
                    mono
                  />
                </View>
              </View>
              <FormField
                label={t('maintenance.routeForm.freightValue')}
                value={freightValue}
                onChangeText={setFreightValue}
                placeholder={t('maintenance.routeForm.freightPlaceholder')}
                keyboardType="decimal-pad"
                error={errors.freightValue}
                mono
              />
              <FormField
                label={t('maintenance.routeForm.installments')}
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
            label={t('maintenance.routeForm.driver')}
            listCategory="driver"
            valueId={driverId}
            onChange={setDriverId}
            placeholder={t('maintenance.routeForm.selectDriver')}
          />
          <View className="flex-row gap-3">
            <View className="flex-1">
              <FormField
                label={t('maintenance.routeForm.tripIncome')}
                value={income}
                onChangeText={setIncome}
                placeholder="e.g. 850"
                keyboardType="decimal-pad"
                mono
              />
            </View>
            <View className="flex-1">
              <FormField
                label={t('maintenance.routeForm.driverReimbursement')}
                value={driverPay}
                onChangeText={setDriverPay}
                placeholder="e.g. 300"
                keyboardType="decimal-pad"
                hint={
                  incomeValue > 0 || driverPayValue > 0
                    ? t('maintenance.routeForm.tripNet', {
                        value: formatMoney(tripNet),
                      })
                    : undefined
                }
                mono
              />
            </View>
          </View>
          <ListSelectField
            label={t('maintenance.routeForm.reason')}
            listCategory="reason"
            valueId={
              reasonItems.find(
                (i) => i.name.toLowerCase() === reason.trim().toLowerCase(),
              )?.id ?? null
            }
            onChange={(_id, item) => {
              setReason(item?.name ?? '');
              if (item)
                setReasonItems((current) =>
                  current.some((entry) => entry.id === item.id)
                    ? current
                    : [...current, item],
                );
            }}
            placeholder={t('maintenance.routeForm.selectReason')}
          />
          <FormField
            label={t('maintenance.routeForm.note')}
            value={notes}
            onChangeText={setNotes}
            placeholder={t('maintenance.routeForm.notePlaceholder')}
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
            disabled={saving || attachmentBusy}
            className="items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {saving
                ? t('common.saving')
                : editingId
                  ? t('common.saveChanges')
                  : t('maintenance.routeForm.addRoute')}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
