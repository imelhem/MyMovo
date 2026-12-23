import { useFocusTask } from '@/hooks/useFocusTask';
import { ReminderDetailBoard } from '@/components/reminder-detail-board';
import { VehicleSelectorHeader } from '@/components/reports/vehicle-selector-header';
import { EmptyScreen } from '@/components/empty-screen';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useRef, useState } from 'react';
import {
  ActivityIndicator,
  Alert,
  FlatList,
  Modal,
  Platform,
  Pressable,
  ScrollView,
  Text,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { MainTabsHeader } from '@/components/main-tabs-header';
import { ThemeScope } from '@/components/theme-scope';
import { useAppTheme } from '@/context/settings';
import { useSession } from '@/context/session';
import { useResetStackOnEntry } from '@/hooks/useResetStackOnEntry';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import {
  loadAttentionWorkspace,
  attentionCounts,
  attentionLogRoute,
  reminderAttentionStatus,
  type AttentionItem,
} from '@/db/attention';
import { getVehicles, displayName, type Vehicle } from '@/db/vehicles';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import { deleteMaintenanceSchedule } from '@/db/maintenanceSchedules';
import {
  reminderScheduleId,
  syncScheduleReminders,
} from '@/db/maintenanceScheduleNotifications';
import { deleteReminder, getReminderById } from '@/db/reminders';
import {
  getDrivers,
  licenseReminders,
  type LicenseReminder,
} from '@/db/drivers';
import { todayISO } from '@/utils/date';
import { formatKm, ltrIsolate } from '@/utils/format';
const SUGGESTIONS = [
  {
    key: 'insurance',
    type: 'reminder',
    name: 'Insurance',
    icon: 'card-outline',
  },
  {
    key: 'oil_change',
    type: 'service',
    name: 'Oil Change',
    icon: 'construct-outline',
  },
  {
    key: 'custom',
    type: 'service',
    name: 'Scheduled Maintenance',
    icon: 'calendar-outline',
  },
  {
    key: 'tire_rotation',
    type: 'service',
    name: 'Tire Rotation',
    icon: 'sync-outline',
  },
  { key: 'taxes', type: 'reminder', name: 'Taxes', icon: 'receipt-outline' },
] as const;
const FILTERS = ['all', 'oneTime', 'repeating'] as const;
export default function RemindersScreen() {
  const db = useSQLiteContext();
  const router = useRouter();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const { can } = useSession();
  const params = useLocalSearchParams<{
    from?: string;
    vehicleId?: string;
    reminderId?: string;
  }>();
  useResetStackOnEntry(params.from === 'settings');
  const openedReminder = useRef<string | null>(null);
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [items, setItems] = useState<AttentionItem[]>([]);
  const [licenses, setLicenses] = useState<LicenseReminder[]>([]);
  const [filter, setFilter] = useState<(typeof FILTERS)[number]>('all');
  const [refresh, setRefresh] = useState(0);
  const [viewing, setViewing] = useState<AttentionItem | null>(null);
  const [confirming, setConfirming] = useState<'delete' | null>(null);
  const [completedMonth, setCompletedMonth] = useState(0);
  const allVehicles = params.vehicleId === 'all';
  const [logging, setLogging] = useState<string | null>(null);
  const vehicle = vehicles.find((v) => v.id === selectedId);
  const loadWorkspace = useCallback(
    async (isCurrent: () => boolean) => {
      void refresh;
      const list = await getVehicles(db);
      const remembered = await getLastVehicleId(db);
      const wanted = params.vehicleId
        ? Number(params.vehicleId)
        : (selectedId ?? remembered);
      const id = allVehicles
        ? null
        : (list.find((v) => v.id === wanted)?.id ?? list[0]?.id ?? null);
      const [entries, drivers] = await Promise.all([
        loadAttentionWorkspace(db, id),
        getDrivers(db),
      ]);
      if (!isCurrent()) return;
      setVehicles(list);
      setSelectedId(id);
      setItems(entries.items);
      setCompletedMonth(entries.completedThisMonth);
      if (params.reminderId && openedReminder.current !== params.reminderId) {
        const reminder = await getReminderById(db, Number(params.reminderId));
        if (!isCurrent()) return;
        if (reminder) {
          const scheduleId = reminderScheduleId(reminder);
          const matching = entries.items.find((item) =>
            scheduleId != null
              ? item.schedule?.id === scheduleId
              : item.reminder?.id === reminder.id,
          );
          const owner = list.find((v) => v.id === reminder.vehicleId);
          setViewing(
            matching ?? {
              key: `reminder:${reminder.id}`,
              kind: 'reminder',
              title: reminder.title,
              dueDate: reminder.dueDate,
              dueOdometer: reminder.dueOdometer,
              status: reminderAttentionStatus(
                reminder,
                owner?.odometer ?? null,
                owner?.odometerUnit,
              ),
              reminder,
              vehicleId: reminder.vehicleId,
            },
          );
          setConfirming(null);
          openedReminder.current = params.reminderId;
        }
      }

      setLicenses(licenseReminders(drivers, todayISO()));
      if (Platform.OS !== 'web')
        void import('@/services/notifications')
          .then(({ notifyNewlyDueReminders, syncReminderNotifications }) => {
            void notifyNewlyDueReminders(db).catch(() => {});
            void syncReminderNotifications(db).catch(() => {});
          })
          .catch(() => {});
    },
    [db, selectedId, params.vehicleId, params.reminderId, refresh, allVehicles],
  );
  const { loading, failed, retry } = useFocusTask(loadWorkspace);

  function edit(item: AttentionItem) {
    if (item.kind === 'safety') {
      router.push({
        pathname: '/safety-checks',
        params: { vehicleId: String(item.vehicleId) },
      });
      return;
    }
    if (item.schedule)
      router.push({
        pathname: '/maintenance-schedule-form',
        params: { id: String(item.schedule.id) },
      });
    else if (item.reminder)
      router.push({
        pathname: '/reminder-form',
        params: { id: String(item.reminder.id) },
      });
  }
  async function log(item: AttentionItem) {
    if (logging) return;
    setLogging(item.key);
    try {
      router.push(await attentionLogRoute(db, item));
    } catch {
      Alert.alert(t('maintenance.logSaveFailed'));
    } finally {
      setLogging(null);
    }
  }
  async function performAction(item: AttentionItem) {
    if (logging) return;
    setLogging(item.key);
    try {
      if (item.schedule) {
        await deleteMaintenanceSchedule(db, item.schedule.id);
        await syncScheduleReminders(db, item.vehicleId);
      } else if (item.reminder) await deleteReminder(db, item.reminder.id);
      setViewing(null);
      setConfirming(null);
      setRefresh((value) => value + 1);
    } catch {
      Alert.alert(t('maintenance.logSaveFailed'));
    } finally {
      setLogging(null);
    }
  }
  const counts = attentionCounts(items);
  const repeated = (item: AttentionItem) =>
    Boolean(
      item.schedule ||
      (item.reminder?.frequencyType &&
        item.reminder.frequencyType !== 'none' &&
        (item.reminder.frequencyValue ?? 0) > 0),
    );
  const visible = items.filter(
    (item) =>
      filter === 'all' ||
      (filter === 'repeating' ? repeated(item) : !repeated(item)),
  );
  if (!loading && !failed && vehicles.length === 0) {
    return (
      <SafeAreaView
        edges={['top', 'bottom']}
        className="flex-1 bg-background pb-24"
      >
        <EmptyScreen
          title={t('vehicles.firstVehicleTitle')}
          description={t('vehicles.firstVehicleHint')}
          action={
            <Pressable
              accessibilityRole="button"
              onPress={() => router.push('/vehicle-form')}
              className="min-h-12 flex-row items-center justify-center gap-2 rounded-2xl bg-brand px-6 py-3.5 active:opacity-90"
            >
              <Ionicons name="add" size={22} color={palette.onBrand} />
              <Text className="font-sans-semibold text-base text-on-brand">
                {t('vehicles.firstVehicleAction')}
              </Text>
            </Pressable>
          }
        />
      </SafeAreaView>
    );
  }
  return (
    <SafeAreaView edges={['bottom']} className="flex-1 bg-background">
      <MainTabsHeader
        title={t('common.tabs.reminders')}
        vehicles={vehicles}
        showVehicleSelector={false}
        selectedId={selectedId}
        onSelectVehicle={(id) => {
          setSelectedId(id);
          router.setParams({ vehicleId: String(id) });
          void setLastVehicleId(db, id);
        }}
        actions={
          can('create') && vehicles.length > 0 ? (
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('maintenance.unified.add')}
              onPress={() =>
                router.push({
                  pathname: '/reminder-form',
                  params:
                    selectedId != null && !allVehicles
                      ? { vehicleId: String(selectedId) }
                      : {},
                })
              }
              className="min-h-11 flex-row items-center gap-2 rounded-xl bg-brand px-4 py-3"
            >
              <Ionicons name="add" size={20} color={palette.onBrand} />
              <Text className="font-sans-semibold text-on-brand">
                {t('maintenance.unified.add')}
              </Text>
            </Pressable>
          ) : undefined
        }
      />
      <VehicleSelectorHeader
        vehicles={vehicles}
        scope={
          allVehicles
            ? { kind: 'all' }
            : { kind: 'vehicle', id: selectedId ?? vehicles[0]?.id ?? 0 }
        }
        onScope={(scope) => {
          router.setParams({
            vehicleId: scope.kind === 'all' ? 'all' : String(scope.id),
          });
          if (scope.kind === 'vehicle') {
            setSelectedId(scope.id);
            void setLastVehicleId(db, scope.id);
          }
        }}
      />
      {loading ? (
        <ActivityIndicator color={palette.brand} size="large" />
      ) : failed ? (
        <Pressable accessibilityRole="button" onPress={retry} className="p-8">
          <Text className="font-sans text-foreground">
            {t('maintenance.unified.retry')}
          </Text>
        </Pressable>
      ) : (
        <FlatList
          data={visible}
          keyExtractor={(item) => item.key}
          contentContainerStyle={{ padding: 16, paddingBottom: 120, gap: 12 }}
          ListHeaderComponent={
            <View className="gap-4 pb-3">
              <View className="flex-row flex-wrap justify-between gap-y-3">
                {[
                  {
                    label: t('maintenance.unified.soon'),
                    value: counts.soon,
                    color: palette.amber,
                  },
                  {
                    label: t('maintenance.unified.overdue'),
                    value: counts.overdue,
                    color: palette.danger,
                  },
                  {
                    label: t('maintenance.unified.completedMonth'),
                    value: completedMonth,
                    color: palette.live,
                  },
                  {
                    label: t('reports.filters.allVehicles'),
                    value: vehicles.length,
                    color: palette.foregroundMuted,
                  },
                ].map((stat) => (
                  <View
                    key={stat.label}
                    style={{
                      width: '48%',
                      borderTopColor: stat.color,
                      borderTopWidth: 2,
                    }}
                    className="gap-3 rounded-2xl border border-border bg-card p-4"
                  >
                    <Text className="font-sans-semibold text-xs uppercase text-foreground-muted">
                      {stat.label}
                    </Text>
                    <Text
                      style={{ color: stat.color }}
                      className="font-mono-bold text-3xl"
                    >
                      {stat.value}
                    </Text>
                  </View>
                ))}
              </View>
              <ScrollView
                horizontal
                showsHorizontalScrollIndicator={false}
                contentContainerStyle={{ gap: 8 }}
              >
                {FILTERS.map((type) => (
                  <Pressable
                    key={type}
                    accessibilityRole="button"
                    accessibilityState={{ selected: filter === type }}
                    onPress={() => setFilter(type)}
                    className={`rounded-full border px-4 py-2 ${filter === type ? 'border-brand bg-brand' : 'border-border bg-card'}`}
                  >
                    <Text
                      className={`font-sans-semibold ${filter === type ? 'text-on-brand' : 'text-foreground'}`}
                    >
                      {t(`maintenance.unified.${type}`)}
                    </Text>
                  </Pressable>
                ))}
              </ScrollView>
              {licenses.length > 0 ? (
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
              ) : null}
            </View>
          }
          ListFooterComponent={
            can('create') && vehicle && filter === 'all' ? (
              <View className="mt-6 gap-3">
                <Text className="font-sans-semibold text-sm uppercase tracking-wider text-foreground-muted">
                  {t('maintenance.suggested.title')}
                </Text>
                <Text className="font-sans text-xs text-foreground-muted">
                  {t('maintenance.suggested.hint')}
                </Text>
                {SUGGESTIONS.filter(
                  (suggestion) =>
                    !items.some(
                      (item) =>
                        [
                          suggestion.name.toLowerCase(),
                          t(
                            `maintenance.suggested.${suggestion.key}`,
                          ).toLowerCase(),
                          suggestion.key === 'oil_change' ? 'engine oil' : '',
                        ]
                          .filter(Boolean)
                          .includes(item.title.trim().toLowerCase()) ||
                        (suggestion.type === 'reminder' &&
                          item.reminder?.category?.toLowerCase() ===
                            suggestion.name.toLowerCase()),
                    ),
                ).map((suggestion) => (
                  <View
                    key={suggestion.key}
                    className="flex-row items-center gap-3 rounded-2xl border border-border bg-card p-4"
                  >
                    <View className="h-11 w-11 items-center justify-center rounded-full bg-background-elevated">
                      <Ionicons
                        name={suggestion.icon}
                        size={23}
                        color={
                          suggestion.type === 'service'
                            ? palette.brand
                            : palette.amber
                        }
                      />
                    </View>
                    <View className="flex-1 gap-1">
                      <Text className="font-sans-semibold text-base text-foreground">
                        {t(`maintenance.suggested.${suggestion.key}`)}
                      </Text>
                      <Text className="font-sans text-xs text-foreground-muted">
                        {t(
                          suggestion.type === 'service'
                            ? 'maintenance.suggested.byMileage'
                            : 'maintenance.suggested.byDate',
                        )}
                      </Text>
                    </View>
                    <Pressable
                      accessibilityRole="button"
                      accessibilityLabel={t(
                        'maintenance.suggested.setupNamed',
                        { name: t(`maintenance.suggested.${suggestion.key}`) },
                      )}
                      onPress={() =>
                        router.push(
                          suggestion.type === 'service'
                            ? {
                                pathname: '/maintenance-schedule-form',
                                params: {
                                  vehicleId: String(vehicle.id),
                                  template: suggestion.key,
                                },
                              }
                            : {
                                pathname: '/reminder-form',
                                params: {
                                  vehicleId: String(vehicle.id),
                                  suggestion: suggestion.key,
                                },
                              },
                        )
                      }
                      className="min-h-11 justify-center rounded-full border border-brand px-4 py-2"
                    >
                      <Text className="font-sans-semibold text-brand">
                        {t('maintenance.suggested.setup')}
                      </Text>
                    </Pressable>
                  </View>
                ))}
              </View>
            ) : null
          }
          ListEmptyComponent={
            <View className="items-center gap-3 py-12">
              <Ionicons
                name="notifications-outline"
                size={36}
                color={palette.foregroundMuted}
              />
              <Text className="text-center font-sans text-foreground-muted">
                {t(
                  vehicle
                    ? 'maintenance.unified.empty'
                    : 'maintenance.addVehicleFirst',
                )}
              </Text>
            </View>
          }
          renderItem={({ item }) => {
            const owner = vehicles.find(
              (vehicle) => vehicle.id === item.vehicleId,
            );
            const color =
              item.status === 'overdue'
                ? palette.danger
                : item.status === 'soon'
                  ? palette.amber
                  : palette.brand;
            return (
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={item.title}
                onPress={() => {
                  setViewing(item);
                  setConfirming(null);
                }}
                style={{ borderLeftColor: color, borderLeftWidth: 4 }}
                className="gap-3 rounded-3xl border border-border bg-card p-4 active:opacity-80"
              >
                <View className="flex-row items-center gap-3">
                  <View
                    style={{ backgroundColor: `${color}1F` }}
                    className="h-11 w-11 items-center justify-center rounded-full"
                  >
                    <Ionicons
                      name={repeated(item) ? 'repeat' : 'notifications-outline'}
                      size={23}
                      color={color}
                    />
                  </View>
                  <View className="flex-1 gap-1">
                    <Text className="font-sans-bold text-lg text-foreground">
                      {item.title}
                    </Text>
                    <Text className="font-sans text-xs text-foreground-muted">
                      {owner ? displayName(owner) : ''} ·{' '}
                      {t(
                        repeated(item)
                          ? 'maintenance.unified.repeating'
                          : 'maintenance.unified.oneTime',
                      )}
                    </Text>
                  </View>
                  <Ionicons
                    name="chevron-forward"
                    size={18}
                    color={palette.foregroundMuted}
                  />
                </View>
                <Text style={{ color }} className="font-sans-semibold text-sm">
                  {t(`maintenance.unified.${item.status}`)}
                </Text>
                <Text className="font-mono text-xs text-foreground-muted">
                  {[
                    item.dueDate,
                    item.dueOdometer == null
                      ? null
                      : formatKm(item.dueOdometer, owner?.odometerUnit),
                  ]
                    .filter(Boolean)
                    .join(' · ') || t('maintenance.unified.noDate')}
                </Text>
              </Pressable>
            );
          }}
        />
      )}
      <Modal
        visible={viewing != null}
        animationType="slide"
        onRequestClose={() => {
          if (!logging) {
            setViewing(null);
            setConfirming(null);
          }
        }}
      >
        <ThemeScope className="flex-1 bg-background">
          <SafeAreaView className="flex-1">
            <ScrollView contentContainerStyle={{ padding: 16, gap: 16 }}>
              {viewing && (
                <>
                  <View className="flex-row items-center gap-3">
                    <Text className="flex-1 font-sans-bold text-xl text-foreground">
                      {t('maintenance.unified.reminder')}
                    </Text>
                    <Pressable
                      accessibilityRole="button"
                      accessibilityLabel={t('common.close')}
                      disabled={logging != null}
                      onPress={() => {
                        setViewing(null);
                        setConfirming(null);
                      }}
                      className="h-11 w-11 items-center justify-center rounded-full bg-background-elevated"
                    >
                      <Ionicons
                        name="close"
                        size={24}
                        color={palette.foreground}
                      />
                    </Pressable>
                  </View>
                  <ReminderDetailBoard
                    item={viewing}
                    vehicle={vehicles.find(
                      (vehicle) => vehicle.id === viewing.vehicleId,
                    )}
                  />
                  {confirming ? (
                    <View className="gap-3 rounded-2xl border border-border bg-card p-4">
                      <Text className="font-sans-semibold text-foreground">
                        {t('common.dialog.deleteReminderMessage', {
                          title: viewing.title,
                        })}
                      </Text>
                      <Pressable
                        accessibilityRole="button"
                        disabled={logging != null}
                        onPress={() => void performAction(viewing)}
                        className="items-center rounded-xl bg-brand py-3"
                      >
                        <Text className="font-sans-semibold text-on-brand">
                          {t('common.delete')}
                        </Text>
                      </Pressable>
                      <Pressable
                        accessibilityRole="button"
                        disabled={logging != null}
                        onPress={() => setConfirming(null)}
                        className="items-center py-3"
                      >
                        <Text className="font-sans text-foreground">
                          {t('common.cancel')}
                        </Text>
                      </Pressable>
                    </View>
                  ) : (
                    <View className="flex-row flex-wrap justify-between gap-y-3">
                      {can('edit') && (
                        <Pressable
                          accessibilityRole="button"
                          onPress={() => {
                            const item = viewing;
                            setViewing(null);
                            edit(item);
                          }}
                          style={{ width: '48%', minHeight: 52 }}
                          className="items-center justify-center rounded-2xl border border-border bg-card py-4"
                        >
                          <Text className="text-center font-sans-semibold text-foreground">
                            {t('common.edit')}
                          </Text>
                        </Pressable>
                      )}
                      {can('delete') && (
                        <Pressable
                          accessibilityRole="button"
                          onPress={() => setConfirming('delete')}
                          style={{ width: '48%', minHeight: 52 }}
                          className="items-center justify-center rounded-2xl border border-danger py-4"
                        >
                          <Text className="font-sans-semibold text-danger">
                            {t('common.delete')}
                          </Text>
                        </Pressable>
                      )}
                      <View
                        style={{ width: '100%' }}
                        className="h-px bg-border"
                      />
                      {can('create') && (
                        <Pressable
                          accessibilityRole="button"
                          disabled={logging != null}
                          onPress={() => {
                            const item = viewing;
                            setViewing(null);
                            void log(item);
                          }}
                          style={{ width: '100%', minHeight: 52 }}
                          className="items-center justify-center rounded-2xl bg-brand py-4"
                        >
                          <Text className="text-center font-sans-semibold text-on-brand">
                            {t(
                              viewing.schedule ||
                                viewing.reminder?.kind !== 'expense'
                                ? 'maintenance.unified.logService'
                                : 'maintenance.unified.logExpense',
                            )}
                          </Text>
                        </Pressable>
                      )}
                    </View>
                  )}
                </>
              )}
            </ScrollView>
          </SafeAreaView>
        </ThemeScope>
      </Modal>
    </SafeAreaView>
  );
}
