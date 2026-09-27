import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState } from 'react';
import { Alert, Image, Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { getDriverById } from '@/db/drivers';
import {
  deleteVehicle,
  displayName,
  getVehicleById,
  getVehicleDriverNames,
  type Vehicle,
} from '@/db/vehicles';
import { formatDateForDisplay, formatKm, fuelTypeLabel } from '@/utils/format';
import { removeVehiclePhoto } from '@/utils/photo';

function InfoRow({
  label,
  value,
  mono,
}: {
  label: string;
  value: string | null;
  mono?: boolean;
}) {
  return (
    <View className="flex-row items-center justify-between gap-3 rounded-2xl border border-border bg-card px-4 py-3">
      <Text className="font-sans text-sm text-foreground-muted">{label}</Text>
      <Text
        className={`text-base text-foreground ${
          mono ? 'font-mono-medium' : 'font-sans-medium'
        }`}
        numberOfLines={1}
      >
        {value || '—'}
      </Text>
    </View>
  );
}

/** SQLite `datetime('now')` value split into a display date and HH:MM time. */
function addedStamp(createdAt: string | null | undefined): string | null {
  const clean = (createdAt ?? '').trim();
  if (clean === '') {
    return null;
  }
  const [date = '', time = ''] = clean.split(/[T ]/);
  if (date === '') {
    return null;
  }
  const clock = time.slice(0, 5);
  return clock === ''
    ? formatDateForDisplay(date)
    : `${formatDateForDisplay(date)} · ${clock}`;
}

export default function VehicleDetailsScreen() {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{ id: string }>();
  const id = Number(params.id);
  const [vehicle, setVehicle] = useState<Vehicle | null>(null);
  const [driverName, setDriverName] = useState<string | null>(null);
  const [driverNames, setDriverNames] = useState<string[]>([]);

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const found = await getVehicleById(db, id);
        if (!active) return;
        setVehicle(found);
        const names = await getVehicleDriverNames(db, id);
        if (!active) return;
        setDriverNames(names);
        const name =
          found?.driverId != null
            ? ((await getDriverById(db, found.driverId))?.name ?? null)
            : null;
        if (active) {
          setDriverName(name);
        }
      }
      load();
      return () => {
        active = false;
      };
    }, [db, id]),
  );

  function handleDelete() {
    if (!vehicle) {
      return;
    }
    Alert.alert(
      t('vehicles.deleteVehicle'),
      t('vehicles.deleteVehicleMessage', { name: displayName(vehicle) }),
      [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t('common.delete'),
          style: 'destructive',
          onPress: async () => {
            await deleteVehicle(db, vehicle.id);
            removeVehiclePhoto(vehicle.photoUri);
            router.back();
          },
        },
      ],
    );
  }

  if (!vehicle) {
    return (
      <SafeAreaView
        edges={['top']}
        className="flex-1 items-center justify-center bg-background"
      >
        <Text className="text-foreground-muted">{t('common.loading')}</Text>
      </SafeAreaView>
    );
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <ScrollView contentContainerClassName="p-4 gap-4 pb-32">
        <View className="flex-row items-center justify-between">
          <Text className="max-w-[70%] font-sans-bold text-2xl text-foreground">
            {displayName(vehicle)}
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

        {vehicle.photoUri ? (
          <Image
            source={{ uri: vehicle.photoUri }}
            className="h-52 w-full rounded-2xl bg-background-elevated"
            resizeMode="cover"
          />
        ) : (
          <View className="h-52 w-full items-center justify-center rounded-2xl bg-background-elevated">
            <Ionicons
              name="car-sport"
              size={56}
              color={palette.foregroundMuted}
            />
          </View>
        )}

        <View className="gap-2">
          <InfoRow label={t('vehicles.detail.make')} value={vehicle.make} />
          <InfoRow label={t('vehicles.detail.model')} value={vehicle.model} />
          <InfoRow
            label={t('vehicles.detail.year')}
            value={vehicle.year != null ? String(vehicle.year) : null}
            mono
          />
          <InfoRow
            label={t('vehicles.detail.plate')}
            value={vehicle.plate}
            mono
          />
          <InfoRow
            label={t('vehicles.detail.fuelType')}
            value={
              vehicle.fuelType ? fuelTypeLabel(vehicle.fuelType) || null : null
            }
          />
          <InfoRow
            label={t('maintenance.drivers.assign')}
            value={
              driverNames.length > 0 ? driverNames.join(' · ') : driverName
            }
          />
          <InfoRow
            label={t('vehicles.detail.odometer')}
            value={
              vehicle.odometer != null
                ? formatKm(vehicle.odometer, vehicle.odometerUnit)
                : null
            }
            mono
          />
          <InfoRow
            label={t('vehicles.detail.added')}
            value={addedStamp(vehicle.createdAt)}
            mono
          />
        </View>

        {vehicle.odometerUnit === 'hours' ? (
          <Pressable
            accessibilityRole="button"
            onPress={() =>
              router.push({
                pathname: '/reading-form',
                params: { vehicleId: String(vehicle.id) },
              })
            }
            className="mt-3 flex-row items-center justify-center gap-2 rounded-2xl border border-brand py-3.5 active:opacity-90"
          >
            <Ionicons name="time" size={18} color={palette.brand} />
            <Text className="font-sans-semibold text-base text-brand">
              {t('common.meter.logHours')}
            </Text>
          </Pressable>
        ) : null}

        <Pressable
          accessibilityRole="button"
          onPress={() =>
            router.push({
              pathname: '/vehicle-form',
              params: { id: String(vehicle.id) },
            })
          }
          className="items-center rounded-2xl border border-brand py-3.5 active:opacity-90"
        >
          <Text className="font-sans-semibold text-base text-brand">
            {t('vehicles.detail.edit')}
          </Text>
        </Pressable>

        <Pressable
          accessibilityRole="button"
          onPress={handleDelete}
          className="items-center rounded-2xl border border-danger py-3 active:opacity-90"
        >
          <Text className="font-sans-semibold text-base text-danger">
            {t('vehicles.detail.delete')}
          </Text>
        </Pressable>
      </ScrollView>
    </SafeAreaView>
  );
}
