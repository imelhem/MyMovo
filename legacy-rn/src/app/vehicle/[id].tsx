import { VehicleIdentityBoard } from '@/components/vehicle-identity-board';
import { isDieselFuel } from '@/db/vehicles';
import { useVehicleDeletion } from '@/hooks/useVehicleDeletion';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState } from 'react';
import { Alert, Pressable, ScrollView, Switch, Text, View } from 'react-native';
import { Image } from 'expo-image';
import { SafeAreaView } from 'react-native-safe-area-context';

import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { getDriverById } from '@/db/drivers';
import {
  displayName,
  getVehicleById,
  getVehicleDriverNames,
  type Vehicle,
  updateVehicle,
} from '@/db/vehicles';
import { formatDateForDisplay } from '@/utils/format';
import { removeVehiclePhoto, saveVehiclePhoto } from '@/utils/photo';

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
  const params = useLocalSearchParams<{ id: string; source?: string }>();
  const id = Number(params.id);
  const [vehicle, setVehicle] = useState<Vehicle | null>(null);
  const [driverName, setDriverName] = useState<string | null>(null);
  const [driverNames, setDriverNames] = useState<string[]>([]);
  const [isActive, setIsActive] = useState<boolean>(true);

  const { requestDelete, deletionDialog } = useVehicleDeletion(async () => {
    router.back();
  });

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
        if (found?.isActive !== undefined) {
          setIsActive(found.isActive);
        }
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
    if (vehicle) requestDelete(vehicle);
  }

  async function pickVehiclePhoto(fromCamera: boolean) {
    if (!vehicle) return;
    const ImagePicker = await import('expo-image-picker');
    const permission = fromCamera
      ? await ImagePicker.requestCameraPermissionsAsync()
      : await ImagePicker.requestMediaLibraryPermissionsAsync();
    if (!permission.granted) {
      Alert.alert(
        t('common.permissions.required'),
        fromCamera
          ? t('vehicles.form.photoCameraAccess')
          : t('vehicles.form.photoLibraryAccess'),
      );
      return;
    }
    try {
      const result = fromCamera
        ? await ImagePicker.launchCameraAsync({
            mediaTypes: ['images'],
            allowsEditing: true,
            aspect: [4, 3],
            quality: 0.8,
          })
        : await ImagePicker.launchImageLibraryAsync({
            mediaTypes: ['images'],
            allowsEditing: true,
            aspect: [4, 3],
            quality: 0.8,
          });
      if (result.canceled) {
        return;
      }
      // Remove old photo
      if (vehicle.photoUri) {
        removeVehiclePhoto(vehicle.photoUri);
      }
      const saved = await saveVehiclePhoto(result.assets[0].uri);
      // Update the vehicle in DB - include required fields
      await updateVehicle(db, id, {
        photoUri: saved,
        make: vehicle.make,
        model: vehicle.model,
      });
      setVehicle((prev) => (prev ? { ...prev, photoUri: saved } : null));
    } catch {
      Alert.alert(
        t('common.permissions.couldNotAddPhoto'),
        t('vehicles.form.couldNotSavePhoto'),
      );
    }
  }

  async function toggleActive() {
    if (!vehicle) {
      return;
    }
    const next = !vehicle.isActive;
    await updateVehicle(db, id, {
      make: vehicle.make,
      model: vehicle.model,
      isActive: next,
    });
    setIsActive(next);
  }

  if (!vehicle) {
    return (
      <SafeAreaView
        edges={['top', 'bottom']}
        className="flex-1 items-center justify-center bg-background"
      >
        <Text className="text-foreground-muted">{t('common.loading')}</Text>
      </SafeAreaView>
    );
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      {deletionDialog}
      <ScrollView contentContainerClassName="p-4 gap-4 pb-32">
        <View className="flex-row items-center justify-between">
          <Text className="max-w-[70%] font-sans-bold text-2xl text-foreground">
            {displayName(vehicle)}
          </Text>
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('common.close')}
            onPress={() => {
              if (params.source === 'widget' || !router.canGoBack()) {
                router.replace('/');
              } else {
                router.back();
              }
            }}
            className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
          >
            <Ionicons name="close" size={22} color={palette.foreground} />
          </Pressable>
        </View>

        {vehicle.photoUri ? (
          <View className="items-center gap-2">
            <Image
              source={vehicle.photoUri}
              accessibilityLabel={displayName(vehicle)}
              style={{
                width: '100%',
                height: 208,
                borderRadius: 16,
                backgroundColor: palette.backgroundElevated,
              }}
              contentFit="contain"
              recyclingKey={`${vehicle.id}:${vehicle.photoUri}`}
              cachePolicy="memory-disk"
            />
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('vehicles.form.changePhoto')}
              onPress={() => pickVehiclePhoto(false)}
              className="items-center gap-1 py-2"
            >
              <Ionicons
                name="camera"
                size={18}
                color={palette.foregroundMuted}
              />
              <Text className="font-sans text-xs text-foreground">
                {t('vehicles.form.changePhoto')}
              </Text>
            </Pressable>
          </View>
        ) : (
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('vehicles.form.addPhoto')}
            onPress={() => pickVehiclePhoto(false)}
            className="h-52 w-full items-center justify-center gap-2 rounded-2xl border border-dashed border-border bg-background-elevated active:opacity-80"
          >
            <Ionicons
              name="camera-outline"
              size={56}
              color={palette.foregroundMuted}
            />
            <Text className="font-sans text-xs text-foreground">
              {t('vehicles.form.addPhoto')}
            </Text>
          </Pressable>
        )}

        <VehicleIdentityBoard vehicle={vehicle} />

        <View className="gap-2">
          <InfoRow label={t('vehicles.detail.make')} value={vehicle.make} />
          <InfoRow label={t('vehicles.detail.model')} value={vehicle.model} />
          <InfoRow
            label={t('vehicles.detail.year')}
            value={vehicle.year != null ? String(vehicle.year) : null}
            mono
          />
          {vehicle.hasAdblue && isDieselFuel(vehicle.fuelType) && (
            <InfoRow
              label={t('vehicles.detail.adblueSystem')}
              value={t('vehicles.form.adblueYes')}
            />
          )}
          <InfoRow
            label={t('maintenance.drivers.assign')}
            value={
              driverNames.length > 0 ? driverNames.join(' · ') : driverName
            }
          />
          <InfoRow
            label={t('vehicles.detail.added')}
            value={addedStamp(vehicle.createdAt)}
            mono
          />
        </View>

        <View className="flex-row items-center justify-between rounded-2xl border border-border bg-card px-4 py-3">
          <Text className="font-sans text-base text-foreground">
            {t('vehicles.detail.active')}
          </Text>
          <Switch
            value={isActive}
            onValueChange={toggleActive}
            trackColor={{ false: palette.border, true: palette.brand }}
            thumbColor={palette.foreground}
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

        <View className="flex-row gap-3">
          <Pressable
            accessibilityRole="button"
            onPress={() =>
              router.push({
                pathname: '/vehicle-form',
                params: { id: String(vehicle.id) },
              })
            }
            className="min-h-12 flex-1 items-center justify-center rounded-2xl border border-brand px-3 py-3.5 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-brand">
              {t('vehicles.detail.edit')}
            </Text>
          </Pressable>

          <Pressable
            accessibilityRole="button"
            onPress={handleDelete}
            className="min-h-12 flex-1 items-center justify-center rounded-2xl border border-danger px-3 py-3.5 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-danger">
              {t('vehicles.detail.delete')}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}
