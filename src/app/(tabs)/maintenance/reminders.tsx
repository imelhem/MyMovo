import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useEffect, useState } from 'react';
import {
  ActivityIndicator,
  Alert,
  FlatList,
  Platform,
  Pressable,
  Text,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { Fab } from '@/components/fab';
import { MaintenanceDueBanner } from '@/components/maintenance-due-banner';
import { ReminderCard } from '@/components/reminder-card';
import { ScreenHeader } from '@/components/screen-header';
import { SwipeableRow } from '@/components/swipeable-row';
import { useAppTheme } from '@/context/settings';
import { useSession } from '@/context/session';
import {
  getDrivers,
  licenseReminders,
  type LicenseReminder,
} from '@/db/drivers';
import {
  deleteReminder,
  getActiveReminders,
  isReminderWithinKm,
  type Reminder,
} from '@/db/reminders';
import {
  getPrimaryVehicle,
  getVehicleById,
  getVehicles,
  type Vehicle,
} from '@/db/vehicles';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import { todayISO } from '@/utils/date';
import { ltrIsolate } from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';

export default function RemindersScreen() {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const { can } = useSession();
  const canDelete = can('delete');
  const db = useSQLiteContext();
  const router = useRouter();
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [vehicle, setVehicle] = useState<Vehicle | null>(null);
  const [reminders, setReminders] = useState<Reminder[]>([]);
  const [licenses, setLicenses] = useState<LicenseReminder[]>([]);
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
          (lastId != null && list.some((v) => v.id === lastId)
            ? lastId
            : null) ??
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
        const [rows, drivers] = await Promise.all([
          v ? getActiveReminders(db, v.id) : Promise.resolve([]),
          getDrivers(db),
        ]);
        if (!active) return;
        setReminders(rows);
        setLicenses(licenseReminders(drivers, todayISO()));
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

  function confirmDelete(reminder: Reminder) {
    Alert.alert(
      t('common.dialog.deleteEntryTitle'),
      t('common.dialog.deleteReminderMessage', { title: reminder.title }),
      [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t('common.delete'),
          style: 'destructive',
          onPress: () => {
            void handleDelete(reminder);
          },
        },
      ],
    );
  }

  function handleMarkDone(reminder: Reminder) {
    router.push({
      pathname:
        reminder.kind === 'expense' ? '/expense-form' : '/maintenance-form',
      params: {
        vehicleId: String(reminder.vehicleId),
        reminderId: String(reminder.id),
      },
    });
  }

  return (
    <SafeAreaView edges={['top']} className="flex-1 bg-background">
      <View className="px-4">
        <ScreenHeader
          title={t('maintenance.remindersTitle')}
          vehicles={vehicles}
          selectedId={selectedId}
          onSelectVehicle={setSelectedId}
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
          ListHeaderComponent={
            licenses.length > 0 ? (
              <View className="mb-4 gap-2">
                <View className="flex-row items-center gap-2">
                  <Ionicons
                    name="card-outline"
                    size={16}
                    color={palette.foregroundMuted}
                  />
                  <Text className="font-sans-semibold text-sm text-foreground">
                    {t('maintenance.drivers.licenseSection')}
                  </Text>
                </View>
                {licenses.map((entry) => {
                  const expired = entry.status === 'expired';
                  const color = expired ? palette.danger : palette.amber;
                  return (
                    <Pressable
                      key={entry.driver.id}
                      accessibilityRole="button"
                      accessibilityLabel={entry.driver.name}
                      onPress={() => router.push('/maintenance/drivers')}
                      className="flex-row items-center gap-3 rounded-2xl border border-border bg-card p-4 active:opacity-80"
                    >
                      <View
                        className="h-10 w-10 items-center justify-center rounded-full"
                        style={{ backgroundColor: `${color}1F` }}
                      >
                        <Ionicons
                          name={expired ? 'alert-circle' : 'time'}
                          size={18}
                          color={color}
                        />
                      </View>
                      <View className="flex-1 gap-0.5">
                        <Text
                          className="font-sans-semibold text-base text-foreground"
                          numberOfLines={1}
                        >
                          {entry.driver.name}
                        </Text>
                        <Text
                          className="font-mono text-xs text-foreground-muted"
                          numberOfLines={1}
                        >
                          {ltrIsolate(
                            [
                              entry.driver.licenseNumber,
                              entry.driver.licenseClass,
                              t('maintenance.drivers.expiryLabel', {
                                date: entry.driver.licenseExpiry ?? '',
                              }),
                            ]
                              .filter(Boolean)
                              .join(' · '),
                          )}
                        </Text>
                      </View>
                      <View
                        className="rounded-full px-2 py-0.5"
                        style={{ backgroundColor: `${color}1F` }}
                      >
                        <Text
                          className="font-mono-semibold text-[11px]"
                          style={{ color }}
                        >
                          {expired
                            ? t('maintenance.drivers.licenseExpired')
                            : t('maintenance.drivers.licenseReminder', {
                                count: entry.daysLeft,
                              })}
                        </Text>
                      </View>
                    </Pressable>
                  );
                })}
              </View>
            ) : null
          }
          ListEmptyComponent={
            <View className="items-center gap-2 px-8 py-24">
              <Ionicons
                name="notifications"
                size={40}
                color={palette.foregroundMuted}
              />
              <Text className="font-sans-semibold text-lg text-foreground">
                {t('maintenance.emptyRemindersTitle')}
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                {vehicle
                  ? t('maintenance.emptyRemindersHint')
                  : t('maintenance.addVehicleFirst')}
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
                onDelete={canDelete ? () => confirmDelete(item) : undefined}
              />
            </SwipeableRow>
          )}
        />
      )}

      <Fab onPress={() => openForm()} />
    </SafeAreaView>
  );
}
