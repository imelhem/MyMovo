import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState } from 'react';
import { Alert, Image, Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { EmptyScreen } from '@/components/empty-screen';
import { useAppTheme } from '@/context/settings';
import {
  deleteVehicle,
  displayName,
  getVehicles,
  type Vehicle,
} from '@/db/vehicles';
import { formatKm } from '@/utils/format';
import { removeVehiclePhoto } from '@/utils/photo';

export default function CarsScreen() {
  const { palette } = useAppTheme();
  const db = useSQLiteContext();
  const router = useRouter();
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const list = await getVehicles(db);
        if (!active) return;
        setVehicles(list);
      }
      load();
      return () => {
        active = false;
      };
    }, [db]),
  );

  function requestDelete(vehicle: Vehicle) {
    Alert.alert(
      'Remove car',
      `Remove "${displayName(vehicle)}"? This deletes all of its fuel logs, expenses and service records.`,
      [
        { text: 'Cancel', style: 'cancel' },
        {
          text: 'Remove',
          style: 'destructive',
          onPress: async () => {
            await deleteVehicle(db, vehicle.id);
            removeVehiclePhoto(vehicle.photoUri);
            const list = await getVehicles(db);
            setVehicles(list);
          },
        },
      ],
    );
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-2xl text-foreground">Cars</Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel="Close"
          onPress={() => router.back()}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
        >
          <Ionicons name="close" size={22} color={palette.foreground} />
        </Pressable>
      </View>

      {vehicles.length === 0 ? (
        <EmptyScreen
          title="No cars yet"
          description="Add your first car to start tracking."
        />
      ) : (
        <ScrollView contentContainerClassName="p-4 pb-16">
          <View className="gap-3">
            {vehicles.map((vehicle) => (
              <View
                key={vehicle.id}
                className="flex-row items-center gap-3 rounded-2xl border border-border bg-card p-3"
              >
                <Pressable
                  accessibilityRole="button"
                  onPress={() =>
                    router.push({
                      pathname: '/vehicle-form',
                      params: { id: String(vehicle.id) },
                    })
                  }
                  className="flex-1 flex-row items-center gap-3 active:opacity-80"
                >
                  {vehicle.photoUri ? (
                    <Image
                      source={{ uri: vehicle.photoUri }}
                      className="h-12 w-12 rounded-xl bg-background-elevated"
                      resizeMode="cover"
                    />
                  ) : (
                    <View className="h-12 w-12 items-center justify-center rounded-xl bg-background-elevated">
                      <Ionicons name="car-sport" size={22} color={palette.foregroundMuted} />
                    </View>
                  )}
                  <View className="flex-1 gap-0.5">
                    <Text className="font-sans-semibold text-base text-foreground">
                      {displayName(vehicle)}
                    </Text>
                    <Text className="font-sans text-sm text-foreground-muted">
                      {[vehicle.make, vehicle.model, vehicle.year != null
                        ? String(vehicle.year)
                        : null,
                      ]
                        .filter(Boolean)
                        .join(' · ') || 'Vehicle'}
                    </Text>
                    <Text className="font-mono text-xs text-foreground-muted">
                      {formatKm(vehicle.odometer, vehicle.odometerUnit)}
                      {vehicle.plate ? ` · ${vehicle.plate}` : ''}
                    </Text>
                  </View>
                </Pressable>
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={`Remove ${displayName(vehicle)}`}
                  onPress={() => requestDelete(vehicle)}
                  hitSlop={8}
                  className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
                >
                  <Ionicons name="trash-outline" size={17} color={palette.brand} />
                </Pressable>
              </View>
            ))}
          </View>

          <Pressable
            accessibilityRole="button"
            onPress={() => router.push('/vehicle-form')}
            className="mt-4 flex-row items-center justify-center gap-2 rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Ionicons name="add" size={20} color="#12161A" />
            <Text className="font-sans-semibold text-base text-on-brand">
              Add car
            </Text>
          </Pressable>
        </ScrollView>
      )}
    </SafeAreaView>
  );
}