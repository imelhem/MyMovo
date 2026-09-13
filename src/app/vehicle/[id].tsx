import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState } from 'react';
import { Alert, Image, Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { useAppTheme } from '@/context/settings';
import {
  deleteVehicle,
  displayName,
  getVehicleById,
  type Vehicle,
} from '@/db/vehicles';
import { formatKm } from '@/utils/format';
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
    <View className="flex-row items-center justify-between rounded-2xl border border-border bg-card px-4 py-3">
      <Text className="font-sans text-sm text-foreground-muted">{label}</Text>
      <Text
        className={`text-base text-foreground ${
          mono ? 'font-mono-medium' : 'font-sans-medium'
        }`}
      >
        {value || '—'}
      </Text>
    </View>
  );
}

export default function VehicleDetailsScreen() {
  const { palette } = useAppTheme();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{ id: string }>();
  const id = Number(params.id);
  const [vehicle, setVehicle] = useState<Vehicle | null>(null);

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const found = await getVehicleById(db, id);
        if (active) {
          setVehicle(found);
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
      'Delete vehicle',
      `Delete "${displayName(vehicle)}"? This also removes all of its fuel logs and expenses.`,
      [
        { text: 'Cancel', style: 'cancel' },
        {
          text: 'Delete',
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
        <Text className="text-foreground-muted">Loading…</Text>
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
            accessibilityLabel="Close"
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
            <Ionicons name="car-sport" size={56} color={palette.foregroundMuted} />
          </View>
        )}

        <View className="gap-2">
          <InfoRow label="Make" value={vehicle.make} />
          <InfoRow label="Model" value={vehicle.model} />
          <InfoRow
            label="Year"
            value={vehicle.year != null ? String(vehicle.year) : null}
            mono
          />
          <InfoRow label="Plate" value={vehicle.plate} mono />
          <InfoRow label="Fuel type" value={vehicle.fuelType} />
          <InfoRow
            label="Odometer"
            value={vehicle.odometer != null ? formatKm(vehicle.odometer, vehicle.odometerUnit) : null}
            mono
          />
        </View>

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
          <Text className="font-sans-semibold text-base text-brand">Edit</Text>
        </Pressable>

        <Pressable
          accessibilityRole="button"
          onPress={handleDelete}
          className="items-center rounded-2xl border border-danger py-3 active:opacity-90"
        >
          <Text className="font-sans-semibold text-base text-danger">Delete</Text>
        </Pressable>
      </ScrollView>
    </SafeAreaView>
  );
}
