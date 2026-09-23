import Ionicons from '@expo/vector-icons/Ionicons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useState } from 'react';
import {
  ActivityIndicator,
  Image,
  Pressable,
  ScrollView,
  Text,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { parseAttachments } from '@/components/attachment-field';
import { useAppTheme } from '@/context/settings';
import { getExpenseById, type Expense } from '@/db/expenses';
import { getFuelLogById, type FuelLog } from '@/db/fuelLogs';
import { getListItems } from '@/db/lists';
import {
  getMaintenanceById,
  type MaintenanceRecord,
} from '@/db/maintenance';
import { getChecklistRunById, type ChecklistRun } from '@/db/checklists';
import { displayName, getVehicleById } from '@/db/vehicles';
import {
  formatKm,
  formatMoney,
  formatTypeName,
} from '@/utils/format';
import type { OdometerUnit } from '@/db/settings';

type Kind = 'fuel' | 'expense' | 'service' | 'checklist';

function DetailRow({
  icon,
  label,
  value,
  mono,
}: {
  icon: keyof typeof Ionicons.glyphMap;
  label: string;
  value: string;
  mono?: boolean;
}) {
  const { palette } = useAppTheme();
  return (
    <View className="flex-row items-center gap-3 py-2">
      <View className="h-9 w-9 items-center justify-center rounded-full bg-background-elevated">
        <Ionicons name={icon} size={17} color={palette.brand} />
      </View>
      <View className="flex-1 gap-0.5">
        <Text className="font-sans text-xs uppercase tracking-wider text-foreground-muted">
          {label}
        </Text>
        <Text
          className={`text-base text-foreground ${mono ? 'font-mono' : 'font-sans-medium'}`}
        >
          {value}
        </Text>
      </View>
    </View>
  );
}

export default function LogViewScreen() {
  const router = useRouter();
  const db = useSQLiteContext();
  const { palette } = useAppTheme();
  const params = useLocalSearchParams<{ kind?: string; id?: string }>();
  const kind = params.kind as Kind | undefined;
  const id = params.id ? Number(params.id) : NaN;

  const [loading, setLoading] = useState(true);
  const [notFound, setNotFound] = useState(false);
  const [vehicleName, setVehicleName] = useState('');
  const [unit, setUnit] = useState<OdometerUnit | undefined>(undefined);
  const [fuel, setFuel] = useState<FuelLog | null>(null);
  const [expense, setExpense] = useState<Expense | null>(null);
  const [service, setService] = useState<MaintenanceRecord | null>(null);
  const [checklist, setChecklist] = useState<ChecklistRun | null>(null);
  const [locationName, setLocationName] = useState<string | null>(null);
  const [driverName, setDriverName] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    async function load() {
      if (kind == null || !Number.isFinite(id)) {
        setNotFound(true);
        setLoading(false);
        return;
      }
      const [places, drivers] = await Promise.all([
        getListItems(db, 'place'),
        getListItems(db, 'driver'),
      ]);
      if (!active) return;

      if (kind === 'fuel') {
        const log = await getFuelLogById(db, id);
        if (!active) return;
        if (!log) {
          setNotFound(true);
        } else {
          setFuel(log);
          const vehicle = await getVehicleById(db, log.vehicleId);
          if (!active) return;
          if (vehicle) {
            setVehicleName(displayName(vehicle));
            setUnit(vehicle.odometerUnit);
          }
        }
      } else if (kind === 'expense') {
        const record = await getExpenseById(db, id);
        if (!active) return;
        if (!record) {
          setNotFound(true);
        } else {
          setExpense(record);
          const vehicle = await getVehicleById(db, record.vehicleId);
          if (!active) return;
          if (vehicle) {
            setVehicleName(displayName(vehicle));
            setUnit(vehicle.odometerUnit);
          }
          if (record.locationId != null) {
            setLocationName(
              places.find((p) => p.id === record.locationId)?.name ?? null,
            );
          }
          if (record.driverId != null) {
            setDriverName(
              drivers.find((d) => d.id === record.driverId)?.name ?? null,
            );
          }
        }
      } else if (kind === 'service') {
        const record = await getMaintenanceById(db, id);
        if (!active) return;
        if (!record) {
          setNotFound(true);
        } else {
          setService(record);
          const vehicle = await getVehicleById(db, record.vehicleId);
          if (!active) return;
          if (vehicle) {
            setVehicleName(displayName(vehicle));
            setUnit(vehicle.odometerUnit);
          }
          if (record.locationId != null) {
            setLocationName(
              places.find((p) => p.id === record.locationId)?.name ?? null,
            );
          }
          if (record.driverId != null) {
            setDriverName(
              drivers.find((d) => d.id === record.driverId)?.name ?? null,
            );
          }
        }
      } else {
        const run = await getChecklistRunById(db, id);
        if (!active) return;
        if (!run) {
          setNotFound(true);
        } else {
          setChecklist(run);
          const vehicle = await getVehicleById(db, run.vehicleId);
          if (!active) return;
          if (vehicle) {
            setVehicleName(displayName(vehicle));
            setUnit(vehicle.odometerUnit);
          }
        }
      }
      setLoading(false);
    }
    load();
    return () => {
      active = false;
    };
  }, [db, kind, id]);

  function openEdit() {
    if (kind === 'fuel' && fuel) {
      router.push({ pathname: '/fuel-log-form', params: { id: String(fuel.id) } });
    } else if (kind === 'expense' && expense) {
      router.push({ pathname: '/expense-form', params: { id: String(expense.id) } });
    } else if (kind === 'service' && service) {
      router.push({
        pathname: '/maintenance-form',
        params: { id: String(service.id) },
      });
    } else if (kind === 'checklist') {
      router.push('/checklists');
    }
  }

  const title =
    kind === 'fuel'
      ? (fuel?.fuelType ?? fuel?.station ?? 'Fuel stop')
      : kind === 'expense'
        ? formatTypeName(expense?.categories ?? []) || expense?.category
        : kind === 'service'
          ? formatTypeName(service?.serviceTypes ?? []) || service?.serviceType
          : (checklist?.templateName ?? 'Checklist');

  const attachments =
    kind === 'expense'
      ? parseAttachments(expense?.attachments ?? null)
      : kind === 'service'
        ? parseAttachments(service?.attachments ?? null)
        : [];

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-xl text-foreground" numberOfLines={1}>
          {loading ? 'Record' : title}
        </Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel="Close"
          onPress={() => router.back()}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
        >
          <Ionicons name="close" size={22} color={palette.foreground} />
        </Pressable>
      </View>

      {loading ? (
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      ) : notFound ? (
        <View className="flex-1 items-center justify-center gap-2 px-8">
          <Text className="font-sans-semibold text-lg text-foreground">
            Record not found
          </Text>
          <Text className="text-center font-sans text-sm text-foreground-muted">
            It may have been deleted.
          </Text>
        </View>
      ) : (
        <ScrollView contentContainerStyle={{ padding: 16, paddingBottom: 32, gap: 12 }}>
          <View className="gap-1 rounded-2xl border border-border bg-card p-4">
            {vehicleName !== '' ? (
              <DetailRow icon="car-sport" label="Vehicle" value={vehicleName} />
            ) : null}

            {fuel ? (
              <>
                <DetailRow icon="water" label="Fuel type" value={fuel.fuelType ?? '—'} />
                <DetailRow
                  icon="calendar"
                  label="Date"
                  value={fuel.date + (fuel.time ? ` · ${fuel.time}` : '')}
                  mono
                />
                {fuel.odometer != null ? (
                  <DetailRow
                    icon="speedometer"
                    label="Odometer"
                    value={formatKm(fuel.odometer, unit)}
                    mono
                  />
                ) : null}
                <DetailRow
                  icon="beaker"
                  label="Amount"
                  value={`${fuel.liters.toFixed(2)} L`}
                  mono
                />
                {fuel.pricePerLiter != null ? (
                  <DetailRow
                    icon="pricetag"
                    label="Price per liter"
                    value={fuel.pricePerLiter.toFixed(3)}
                    mono
                  />
                ) : null}
                <DetailRow icon="cash" label="Total cost" value={formatMoney(fuel.cost)} mono />
                {fuel.station ? (
                  <DetailRow icon="business" label="Station" value={fuel.station} />
                ) : null}
                {fuel.fullTank ? (
                  <DetailRow icon="checkmark-circle" label="Tank" value="Full tank" />
                ) : null}
                {fuel.notes ? (
                  <DetailRow icon="document-text" label="Notes" value={fuel.notes} />
                ) : null}
              </>
            ) : null}

            {expense ? (
              <>
                {expense.title ? (
                  <DetailRow icon="text" label="Title" value={expense.title} />
                ) : null}
                <DetailRow
                  icon="calendar"
                  label="Date"
                  value={expense.date + (expense.time ? ` · ${expense.time}` : '')}
                  mono
                />
                {expense.odometer != null ? (
                  <DetailRow
                    icon="speedometer"
                    label="Odometer"
                    value={formatKm(expense.odometer, unit)}
                    mono
                  />
                ) : null}
                {expense.items.map((item) => (
                  <DetailRow
                    key={item.category}
                    icon="pricetag"
                    label={item.category}
                    value={formatMoney(item.amount)}
                    mono
                  />
                ))}
                {expense.discount > 0 ? (
                  <DetailRow
                    icon="cut"
                    label="Discount"
                    value={formatMoney(expense.discount)}
                    mono
                  />
                ) : null}
                <DetailRow icon="cash" label="Total" value={formatMoney(expense.amount)} mono />
                {locationName ? (
                  <DetailRow icon="location" label="Location" value={locationName} />
                ) : null}
                {driverName ? (
                  <DetailRow icon="person" label="Driver" value={driverName} />
                ) : null}
                {expense.paymentMethod ? (
                  <DetailRow icon="card" label="Payment" value={expense.paymentMethod} />
                ) : null}
                {expense.description ? (
                  <DetailRow icon="document-text" label="Description" value={expense.description} />
                ) : null}
                {expense.notes ? (
                  <DetailRow icon="reader" label="Notes" value={expense.notes} />
                ) : null}
              </>
            ) : null}

            {service ? (
              <>
                {service.title ? (
                  <DetailRow icon="text" label="Title" value={service.title} />
                ) : null}
                <DetailRow
                  icon="calendar"
                  label="Date"
                  value={service.date + (service.time ? ` · ${service.time}` : '')}
                  mono
                />
                {service.odometer != null ? (
                  <DetailRow
                    icon="speedometer"
                    label="Odometer"
                    value={formatKm(service.odometer, unit)}
                    mono
                  />
                ) : null}
                {service.items.map((item) => (
                  <DetailRow
                    key={item.serviceType}
                    icon="construct"
                    label={item.serviceType}
                    value={formatMoney(item.amount)}
                    mono
                  />
                ))}
                {service.discount > 0 ? (
                  <DetailRow
                    icon="cut"
                    label="Discount"
                    value={formatMoney(service.discount)}
                    mono
                  />
                ) : null}
                <DetailRow icon="cash" label="Total" value={formatMoney(service.totalCost)} mono />
                {locationName ? (
                  <DetailRow icon="location" label="Location" value={locationName} />
                ) : null}
                {driverName ? (
                  <DetailRow icon="person" label="Driver" value={driverName} />
                ) : null}
                {service.paymentMethod ? (
                  <DetailRow icon="card" label="Payment" value={service.paymentMethod} />
                ) : null}
                {service.description ? (
                  <DetailRow icon="document-text" label="Description" value={service.description} />
                ) : null}
                {service.notes ? (
                  <DetailRow icon="reader" label="Notes" value={service.notes} />
                ) : null}
              </>
            ) : null}

            {checklist ? (
              <>
                <DetailRow
                  icon="calendar"
                  label="Date"
                  value={checklist.date + (checklist.time ? ` · ${checklist.time}` : '')}
                  mono
                />
                {checklist.items.map((item) => (
                  <DetailRow
                    key={item.id}
                    icon={item.checked ? 'checkmark-circle' : 'ellipse-outline'}
                    label={item.checked ? 'Checked' : 'Unchecked'}
                    value={item.label}
                  />
                ))}
                {checklist.notes ? (
                  <DetailRow icon="reader" label="Notes" value={checklist.notes} />
                ) : null}
              </>
            ) : null}
          </View>

          {attachments.length > 0 ? (
            <View className="gap-2 rounded-2xl border border-border bg-card p-4">
              <Text className="font-sans-medium text-sm text-foreground">
                Attachments ({attachments.length})
              </Text>
              <View className="flex-row flex-wrap gap-2">
                {attachments.map((uri) => (
                  <Image
                    key={uri}
                    source={{ uri }}
                    className="h-[72px] w-[72px] rounded-2xl border border-border"
                  />
                ))}
              </View>
            </View>
          ) : null}

          <Pressable
            accessibilityRole="button"
            onPress={openEdit}
            className="flex-row items-center justify-center gap-2 rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Ionicons name="create-outline" size={18} color={palette.onBrand} />
            <Text className="font-sans-semibold text-base text-on-brand">
              Edit
            </Text>
          </Pressable>
        </ScrollView>
      )}
    </SafeAreaView>
  );
}
