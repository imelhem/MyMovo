import { useInactiveVehicleGuard } from '@/hooks/useInactiveVehicleGuard';
import { useLogValidation } from '@/hooks/useLogValidation';
import {
  AttachmentField,
  parseAttachments,
} from '@/components/attachment-field';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useRef, useState } from 'react';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import {
  Alert,
  KeyboardAvoidingView,
  Modal,
  Platform,
  Pressable,
  ScrollView,
  Text,
  View,
} from 'react-native';

import { DateField } from '@/components/date-field';
import { FormField } from '@/components/form-field';
import { ListSelectField } from '@/components/list-select-field';
import { ThemeScope } from '@/components/theme-scope';
import { TimeField } from '@/components/time-field';
import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import { createIncome, getIncomeById, updateIncome } from '@/db/incomes';
import {
  getLastVehicleId,
  setLastVehicleId,
  type OdometerUnit,
} from '@/db/settings';
import {
  getPrimaryVehicle,
  getVehicles,
  getLatestOdometerReading,
  type Vehicle,
} from '@/db/vehicles';
import { getRoutes, type Route } from '@/db/routes';
import { getListItems, type ListItem } from '@/db/lists';
import { isValidISODate, isValidTime, nowTime, todayISO } from '@/utils/date';
import { formatKm } from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type FieldErrors = {
  date?: string;
  time?: string;
  source?: string;
  amount?: string;
  odometer?: string;
};

function parseNum(text: string): number | null {
  const trimmed = text.trim();
  if (trimmed === '') {
    return null;
  }
  const n = Number(trimmed);
  return Number.isFinite(n) ? n : null;
}

export default function IncomeFormScreen() {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const { validateLog, validationDialog } = useLogValidation();
  useSettingsSnapshot();
  const router = useRouter();
  const params = useLocalSearchParams<{ id?: string; vehicleId?: string }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicle, setVehicle] = useState<Vehicle | null>(null);
  const { ensureVehicleActive, inactiveVehicleDialog } =
    useInactiveVehicleGuard(vehicle?.id ?? null, !editingId);
  const [odometerUnit, setOdometerUnit] = useState<OdometerUnit | undefined>(
    undefined,
  );
  const [lastReading, setLastReading] = useState<number | null>(null);
  const [date, setDate] = useState(todayISO());
  const [time, setTime] = useState(nowTime());
  const [source, setSource] = useState('');
  const [description, setDescription] = useState('');
  const [amount, setAmount] = useState('');
  const [driverId, setDriverId] = useState<number | null>(null);
  const [routeId, setRouteId] = useState<number | null>(null);
  const [routes, setRoutes] = useState<Route[]>([]);
  const [routeOpen, setRouteOpen] = useState(false);
  const [odometer, setOdometer] = useState('');
  const [paymentMethod, setPaymentMethod] = useState('');
  const [paymentItems, setPaymentItems] = useState<ListItem[]>([]);
  const [sources, setSources] = useState<ListItem[]>([]);
  const [notes, setNotes] = useState('');
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);
  const [attachmentBusy, setAttachmentBusy] = useState(false);
  const [attachments, setAttachments] = useState<string[]>([]);
  const vehicleRequest = useRef(0);
  const [vehicleLoading, setVehicleLoading] = useState(false);
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);

  async function applyVehicle(selected: Vehicle | null) {
    setVehicle(selected);
    setOdometerUnit(selected?.odometerUnit);
    setRoutes([]);
    setLastReading(null);
    if (!selected) return;
    const request = ++vehicleRequest.current;
    setVehicleLoading(true);
    try {
      const [reading, routeList] = await Promise.all([
        getLatestOdometerReading(db, selected.id),
        getRoutes(db, selected.id),
      ]);
      if (request !== vehicleRequest.current) return;
      setLastReading(reading);
      setRoutes(routeList);
      if (!editingId) setOdometer(reading != null ? String(reading + 1) : '');
    } finally {
      if (request === vehicleRequest.current) setVehicleLoading(false);
    }
  }

  useEffect(() => {
    let active = true;
    async function load() {
      const list = await getVehicles(db);
      if (!active) return;
      setVehicles(list);
      let found =
        params.vehicleId != null
          ? (list.find((v) => v.id === Number(params.vehicleId)) ?? null)
          : null;
      if (!found) {
        const lastId = await getLastVehicleId(db);
        found =
          lastId != null ? (list.find((v) => v.id === lastId) ?? null) : null;
      }
      if (!found) {
        found = list[0] ?? (await getPrimaryVehicle(db));
      }
      if (!active) return;
      if (found) {
        void setLastVehicleId(db, found.id);
      }
      await applyVehicle(found);
      const sourceItems = await getListItems(db, 'income_source');
      if (!active) return;
      setSources(sourceItems);
      const methods = await getListItems(db, 'payment_method');
      if (!active) return;
      setPaymentItems(methods);
      if (editingId) {
        const income = await getIncomeById(db, editingId);
        if (!active || !income) return;
        const recordVehicle =
          list.find((v) => v.id === income.vehicleId) ?? null;
        await applyVehicle(recordVehicle);
        if (!active) return;
        setAttachments(parseAttachments(income.attachments));
        setDate(income.date);
        setTime(income.time ?? '');
        setSource(income.source);
        setDescription(income.description ?? '');
        setAmount(income.amount > 0 ? String(income.amount) : '');
        setDriverId(income.driverId);
        setRouteId(income.routeId);
        setOdometer(income.odometer != null ? String(income.odometer) : '');
        setPaymentMethod(income.paymentMethod ?? '');
        setNotes(income.notes ?? '');
        return;
      }
    }
    load();

    return () => {
      active = false;
      vehicleRequest.current += 1;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [db, editingId, params.vehicleId]);

  const sourceId =
    sources.find((s) => s.name.toLowerCase() === source.trim().toLowerCase())
      ?.id ?? null;
  const selectedRoute = routes.find((r) => r.id === routeId) ?? null;
  const paymentValueId =
    paymentItems.find(
      (i) => i.name.toLowerCase() === paymentMethod.trim().toLowerCase(),
    )?.id ?? null;

  async function handleSave() {
    if (saving || vehicleLoading || attachmentBusy) return;
    if (vehicle == null) {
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
    const amountValue = parseNum(amount);
    if (amountValue == null || amountValue <= 0) {
      next.amount = t('maintenance.income.amountRequired');
    }
    const odometerValue = odometer.trim() === '' ? null : parseNum(odometer);
    if (
      odometer.trim() !== '' &&
      (odometerValue == null || odometerValue < 0)
    ) {
      next.odometer = t('common.validation.invalidOdometer');
    }
    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    if (
      !(await validateLog({
        kind: 'income',
        vehicleId: vehicle.id,
        id: editingId,
        date,
        time,
        category: source,
        amount: amountValue,
        odometer: odometerValue,
      }))
    )
      return;

    setSaving(true);
    try {
      const input = {
        vehicleId: vehicle.id,
        date: date.trim(),
        time: time.trim() === '' ? null : time.trim(),
        source: source.trim(),
        description: description.trim() === '' ? null : description.trim(),
        amount: amountValue ?? 0,
        routeId,
        driverId,
        odometer: odometerValue,
        paymentMethod:
          paymentMethod.trim() === '' ? null : paymentMethod.trim(),
        attachments: attachments.length ? JSON.stringify(attachments) : null,
        notes: notes.trim() === '' ? null : notes.trim(),
      };
      if (editingId) {
        await updateIncome(db, editingId, input);
      } else {
        await createIncome(db, input);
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
            ? t('maintenance.income.edit')
            : t('maintenance.income.new')}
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
            selectedId={vehicle?.id ?? null}
            onSelect={(id, returnedVehicle) => {
              if (returnedVehicle)
                setVehicles((current) => [
                  ...current.filter((vehicle) => vehicle.id !== id),
                  returnedVehicle,
                ]);
              const selectedVehicle =
                returnedVehicle ?? vehicles.find((v) => v.id === id);
              if (!selectedVehicle || (id === vehicle?.id && !returnedVehicle))
                return;
              setErrors({});
              setRouteId(null);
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
          <ListSelectField
            label={t('maintenance.income.source')}
            listCategory="income_source"
            valueId={sourceId}
            onChange={(_id, item) => {
              setSource(item?.name ?? '');
              if (item)
                setSources((current) =>
                  current.some((entry) => entry.id === item.id)
                    ? current
                    : [...current, item],
                );
            }}
            placeholder={t('maintenance.income.selectSource')}
            error={errors.source}
          />
          <FormField
            label={t('maintenance.income.description')}
            value={description}
            onChangeText={setDescription}
            placeholder={t('maintenance.income.descriptionPlaceholder')}
            autoCapitalize="sentences"
          />
          <FormField
            label={t('maintenance.income.amount')}
            value={amount}
            onChangeText={setAmount}
            placeholder="e.g. 850"
            keyboardType="decimal-pad"
            error={errors.amount}
            mono
          />
          <ListSelectField
            label={t('maintenance.income.driver')}
            listCategory="driver"
            valueId={driverId}
            onChange={setDriverId}
            placeholder={t('maintenance.income.selectDriver')}
          />
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {t('maintenance.income.route')}
            </Text>
            <Pressable
              accessibilityRole="button"
              onPress={() => {
                if (routes.length === 0) {
                  return;
                }
                setRouteOpen(true);
              }}
              className="flex-row items-center gap-3 rounded-2xl border border-border bg-card py-2.5 pe-2.5 ps-4 active:opacity-80"
            >
              <Text
                className={`flex-1 font-sans text-base ${
                  selectedRoute ? 'text-foreground' : 'text-foreground-muted'
                }`}
                numberOfLines={1}
              >
                {selectedRoute
                  ? t('maintenance.income.routeLabel', {
                      date:
                        selectedRoute.endDate ?? selectedRoute.startDate ?? '',
                      distance: selectedRoute.distance,
                    })
                  : t('maintenance.income.selectRoute')}
              </Text>
              <View className="h-9 w-9 items-center justify-center rounded-full bg-brand">
                <Ionicons name="add" size={22} color={palette.onBrand} />
              </View>
            </Pressable>
          </View>
          <FormField
            label={t('maintenance.income.odometerWithUnit', {
              unit:
                odometerUnit === 'mi'
                  ? 'mi'
                  : odometerUnit === 'hours'
                    ? 'hrs'
                    : 'km',
            })}
            value={odometer}
            onChangeText={setOdometer}
            placeholder="e.g. 45000"
            keyboardType="number-pad"
            error={errors.odometer}
            hint={
              lastReading != null
                ? t('maintenance.income.lastRecorded', {
                    value: formatKm(lastReading, odometerUnit),
                  })
                : undefined
            }
            mono
          />
          <ListSelectField
            label={t('maintenance.income.paymentMethod')}
            listCategory="payment_method"
            valueId={paymentValueId}
            onChange={(_id, item) => {
              setPaymentMethod(item?.name ?? '');
              if (item)
                setPaymentItems((current) =>
                  current.some((entry) => entry.id === item.id)
                    ? current
                    : [...current, item],
                );
            }}
            placeholder={t('maintenance.income.selectPayment')}
          />
          <FormField
            label={t('maintenance.income.notes')}
            value={notes}
            onChangeText={setNotes}
            placeholder={t('maintenance.income.notesPlaceholder')}
            multiline
          />
          <AttachmentField
            value={attachments}
            onChange={setAttachments}
            onBusyChange={setAttachmentBusy}
          />
          <Pressable
            accessibilityRole="button"
            onPress={() => void handleSave()}
            disabled={saving || vehicleLoading || attachmentBusy}
            className="items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {saving
                ? t('common.saving')
                : editingId
                  ? t('common.saveChanges')
                  : t('maintenance.income.add')}
            </Text>
          </Pressable>
        </View>
      </ScrollView>

      <Modal
        visible={routeOpen}
        transparent
        animationType="fade"
        onRequestClose={() => setRouteOpen(false)}
      >
        <ThemeScope className="flex-1">
          <View className="flex-1 items-center justify-center bg-black/60 px-6">
            <View className="max-h-[80%] w-full rounded-[20px] border border-border bg-card p-4">
              <View className="flex-row items-center justify-between pb-3">
                <Text className="font-sans-bold text-lg text-foreground">
                  {t('maintenance.income.route')}
                </Text>
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={t('common.close')}
                  onPress={() => setRouteOpen(false)}
                  className="h-9 w-9 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
                >
                  <Ionicons name="close" size={20} color={palette.foreground} />
                </Pressable>
              </View>
              <ScrollView contentContainerStyle={{ gap: 4, paddingBottom: 4 }}>
                {routeId != null ? (
                  <Pressable
                    accessibilityRole="button"
                    onPress={() => {
                      setRouteId(null);
                      setRouteOpen(false);
                    }}
                    className="flex-row items-center gap-3 rounded-2xl px-3 py-3 active:bg-background-elevated"
                  >
                    <Ionicons
                      name="close-circle-outline"
                      size={22}
                      color={palette.foregroundMuted}
                    />
                    <Text className="flex-1 font-sans text-base text-foreground-muted">
                      {t('common.listSelect.clearSelection')}
                    </Text>
                  </Pressable>
                ) : null}
                {routes.map((route) => {
                  const active = route.id === routeId;
                  return (
                    <Pressable
                      key={route.id}
                      accessibilityRole="radio"
                      accessibilityState={{ selected: active }}
                      onPress={() => {
                        setRouteId(active ? null : route.id);
                        setRouteOpen(false);
                      }}
                      className="flex-row items-center gap-3 rounded-2xl px-3 py-3 active:bg-background-elevated"
                    >
                      <Ionicons
                        name={
                          route.routeType === 'freight' ? 'cube' : 'navigate'
                        }
                        size={20}
                        color={palette.brand}
                      />
                      <Text className="flex-1 font-sans text-base text-foreground">
                        {t('maintenance.income.routeLabel', {
                          date: route.endDate ?? route.startDate ?? '',
                          distance: route.distance,
                        })}
                      </Text>
                    </Pressable>
                  );
                })}
              </ScrollView>
              <Pressable
                accessibilityRole="button"
                onPress={() => setRouteOpen(false)}
                className="mt-3 items-center rounded-2xl bg-brand py-3.5 active:opacity-90"
              >
                <Text className="font-sans-semibold text-base text-on-brand">
                  {t('common.listSelect.done')}
                </Text>
              </Pressable>
            </View>
          </View>
        </ThemeScope>
      </Modal>
    </KeyboardAvoidingView>
  );
}
