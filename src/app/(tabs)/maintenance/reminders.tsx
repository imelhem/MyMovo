import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useEffect, useState } from 'react';
import { ActivityIndicator, FlatList, Platform, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { Fab } from '@/components/fab';
import { MaintenanceDueBanner } from '@/components/maintenance-due-banner';
import { ReminderCard } from '@/components/reminder-card';
import { SwipeableRow } from '@/components/swipeable-row';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import { useAppTheme } from '@/context/settings';
import {
  deleteReminder,
  getActiveReminders,
  isReminderWithinKm,
  type Reminder,
} from '@/db/reminders';
import { getPrimaryVehicle, getVehicleById, getVehicles, type Vehicle } from '@/db/vehicles';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';

export default function RemindersScreen() {
  const { palette } = useAppTheme();
  const db = useSQLiteContext();
  const router = useRouter();
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [vehicle, setVehicle] = useState<Vehicle | null>(null);
  const [reminders, setReminders] = useState<Reminder[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (selectedId != null) {
      void setLastVehicleId(db, selectedId);
    }
  }, [db, selectedId]);

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const list = await getVehicles(db);
        if (!active) return;
        setVehicles(list);
        const lastId = await getLastVehicleId(db);
        const resolved =
          (lastId != null && list.some((v) => v.id === lastId) ? lastId : null) ??
          list[0]?.id ??
          (await getPrimaryVehicle(db))?.id ??
          null;
        if (!active) return;
        setSelectedId(resolved);
        setLoading(false);
      }
      load();
      return () => {
        active = false;
      };
    }, [db]),
  );

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        if (selectedId == null) {
          setVehicle(null);
          setReminders([]);
          return;
        }
        const v = await getVehicleById(db, selectedId);
        if (!active) return;
        setVehicle(v);
        setReminders(v ? await getActiveReminders(db, v.id) : []);
        if (Platform.OS !== 'web') {
          import('@/services/notifications').then(
            ({ notifyNewlyDueReminders, syncReminderNotifications }) => {
              notifyNewlyDueReminders(db).catch(() => {});
              syncReminderNotifications(db).catch(() => {});
            },
          );
        }
      }
      load();
      return () => {
        active = false;
      };
    }, [db, selectedId]),
  );

  const dentroDe500 = reminders.filter((r) =>
    isReminderWithinKm(r, vehicle?.odometer ?? null, 500),
  );

  function openForm(id?: number) {
    router.push(
      id
        ? { pathname: '/reminder-form', params: { id: String(id) } }
        : '/reminder-form',
    );
  }

  async function handleDelete(reminder: Reminder) {
    await deleteReminder(db, reminder.id);
    setReminders((prev) => prev.filter((item) => item.id !== reminder.id));
  }

  function handleMarkDone(reminder: Reminder) {
    router.push({
      pathname: reminder.kind === 'expense' ? '/expense-form' : '/maintenance-form',
      params: {
        vehicleId: String(reminder.vehicleId),
        reminderId: String(reminder.id),
      },
    });
  }

  return (
    <SafeAreaView edges={['top']} className="flex-1 bg-background">
      <View className="flex-row items-center gap-2 px-4 pb-2 pt-4">
        <Text className="flex-1 font-sans-bold text-2xl text-foreground">
          Reminders
        </Text>
        <VehicleDropdown
          vehicles={vehicles}
          selectedId={selectedId}
          onSelect={setSelectedId}
          compact
        />
      </View>

      {dentroDe500.length > 0 ? (
        <View className="px-4 pb-2">
          <MaintenanceDueBanner
            pending={dentroDe500}
            unit={vehicle?.odometerUnit}
            onPress={() => router.push('/maintenance')}
          />
        </View>
      ) : null}

      {loading ? (
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      ) : (
        <FlatList
          data={reminders}
          keyExtractor={(item) => String(item.id)}
          contentContainerStyle={{ padding: 16, paddingBottom: 120, gap: 12 }}
          ListEmptyComponent={
            <View className="items-center gap-2 px-8 py-24">
              <Ionicons name="notifications" size={40} color={palette.foregroundMuted} />
              <Text className="font-sans-semibold text-lg text-foreground">
                No active reminders
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                {vehicle
                  ? 'Tap + to create a date or odometer reminder.'
                  : 'Add a vehicle in Garage first.'}
              </Text>
            </View>
          }
          renderItem={({ item }) => (
            <SwipeableRow onDelete={() => handleDelete(item)}>
              <ReminderCard
                reminder={item}
                odometer={vehicle?.odometer ?? null}
                unit={vehicle?.odometerUnit}
                onPress={() => openForm(item.id)}
                onMarkDone={() => handleMarkDone(item)}
              />
            </SwipeableRow>
          )}
        />
      )}

      <Fab onPress={() => openForm()} />
    </SafeAreaView>
  );
}