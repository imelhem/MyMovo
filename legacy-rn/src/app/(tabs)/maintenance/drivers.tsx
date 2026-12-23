import { useFocusTask } from '@/hooks/useFocusTask';
import { LoadError } from '@/components/load-error';
import { getFleetSummary, type FleetSummary } from '@/db/fleet';
import { formatMoney } from '@/utils/format';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useLocalSearchParams } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState } from 'react';
import {
  ActivityIndicator,
  Alert,
  FlatList,
  KeyboardAvoidingView,
  Modal,
  Platform,
  Pressable,
  ScrollView,
  Switch,
  Text,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { useSession } from '@/context/session';
import { ThemeScope } from '@/components/theme-scope';
import { DateField } from '@/components/date-field';
import { FormField } from '@/components/form-field';
import { SwipeableRow } from '@/components/swipeable-row';
import { useAppTheme } from '@/context/settings';
import { useResetStackOnEntry } from '@/hooks/useResetStackOnEntry';
import {
  createDriver,
  deleteDriver,
  getDriverUsageCounts,
  getDriverUsage,
  getDrivers,
  licenseStatus,
  updateDriver,
  type Driver,
} from '@/db/drivers';
import { isValidISODate, todayISO } from '@/utils/date';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { ScreenHeader } from '@/components/screen-header';

type Draft = {
  id: number | null;
  name: string;
  phone: string;
  email: string;
  licenseNumber: string;
  licenseClass: string;
  licenseExpiry: string;
  notes: string;
  isActive: boolean;
};

const EMPTY_DRAFT: Draft = {
  id: null,
  name: '',
  phone: '',
  email: '',
  licenseNumber: '',
  licenseClass: '',
  licenseExpiry: '',
  notes: '',
  isActive: true,
};

export default function DriversScreen() {
  const { from } = useLocalSearchParams<{ from?: string }>();
  // Opened from the "Drivers" row in Settings.
  useResetStackOnEntry(from === 'settings');
  const db = useSQLiteContext();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const { can } = useSession();
  const [viewDriver, setViewDriver] = useState<Driver | null>(null);
  const [drivers, setDrivers] = useState<Driver[]>([]);
  const [usage, setUsage] = useState<Record<number, number>>({});
  const [driverRollup, setDriverRollup] = useState<
    FleetSummary['driverRollup']
  >([]);
  const [open, setOpen] = useState(false);
  const [draft, setDraft] = useState<Draft>(EMPTY_DRAFT);
  const [saving, setSaving] = useState(false);
  const today = todayISO();

  const loadDrivers = useCallback(
    async (isCurrent: () => boolean) => {
      const [list, counts, fleet] = await Promise.all([
        getDrivers(db),
        getDriverUsageCounts(db),
        getFleetSummary(db, `${todayISO().slice(0, 7)}-01`),
      ]);
      if (!isCurrent()) return;
      setDrivers(list);
      setUsage(counts);
      setDriverRollup(fleet.driverRollup);
    },
    [db],
  );
  const { loading, failed, retry, refresh } = useFocusTask(loadDrivers);

  function openAdd() {
    setDraft(EMPTY_DRAFT);
    setOpen(true);
  }

  function openEdit(driver: Driver) {
    setDraft({
      id: driver.id,
      name: driver.name,
      phone: driver.phone ?? '',
      email: driver.email ?? '',
      licenseNumber: driver.licenseNumber ?? '',
      licenseClass: driver.licenseClass ?? '',
      licenseExpiry: driver.licenseExpiry ?? '',
      notes: driver.notes ?? '',
      isActive: driver.isActive,
    });
    setOpen(true);
  }

  async function handleSave() {
    const name = draft.name.trim();
    if (name === '') {
      Alert.alert(
        t('common.validation.required'),
        t('maintenance.drivers.nameRequired'),
      );
      return;
    }
    if (
      draft.licenseExpiry.trim() !== '' &&
      !isValidISODate(draft.licenseExpiry)
    ) {
      Alert.alert(
        t('common.validation.invalidDate'),
        t('maintenance.drivers.expiryInvalid'),
      );
      return;
    }
    setSaving(true);
    try {
      const input = {
        name,
        phone: draft.phone,
        email: draft.email,
        licenseNumber: draft.licenseNumber,
        licenseClass: draft.licenseClass,
        licenseExpiry: draft.licenseExpiry,
        notes: draft.notes,
        isActive: draft.isActive,
      };
      if (draft.id != null) {
        await updateDriver(db, draft.id, input);
      } else {
        await createDriver(db, input);
      }
      setOpen(false);
      await refresh();
    } finally {
      setSaving(false);
    }
  }

  async function requestDelete(driver: Driver) {
    if (!can('delete')) return;
    const counts = await getDriverUsage(db, driver.id);
    const count = Object.values(counts).reduce((sum, value) => sum + value, 0);
    const remove = async () => {
      try {
        await deleteDriver(db, driver.id);
        setViewDriver(null);
        await refresh();
      } catch {
        Alert.alert(t('common.listSelect.saveFailed'));
      }
    };
    Alert.alert(
      t('common.dialog.deleteEntryTitle'),
      t('maintenance.drivers.deleteMessage', { name: driver.name }),
      [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t('common.delete'),
          style: 'destructive',
          onPress: () => {
            if (count > 0)
              Alert.alert(
                t('maintenance.drivers.linkedWarningTitle'),
                t('maintenance.drivers.linkedWarning', {
                  name: driver.name,
                  count,
                }),
                [
                  { text: t('common.cancel'), style: 'cancel' },
                  {
                    text: t('common.delete'),
                    style: 'destructive',
                    onPress: () => void remove(),
                  },
                ],
              );
            else void remove();
          },
        },
      ],
    );
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="px-4">
        <ScreenHeader
          title={t('maintenance.drivers.title')}
          subtitle={t('maintenance.drivers.subtitle')}
          backTo="/settings"
        />
      </View>

      {failed ? (
        <LoadError onRetry={retry} />
      ) : loading ? (
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      ) : (
        <FlatList
          data={drivers}
          keyExtractor={(item) => String(item.id)}
          contentContainerStyle={{ padding: 16, paddingBottom: 120, gap: 12 }}
          ListHeaderComponent={
            driverRollup.length > 0 ? (
              <View className="mb-4 gap-3 rounded-3xl border border-border bg-card p-4">
                <Text className="font-sans-semibold text-lg text-foreground">
                  {t('maintenance.fleet.driverRollup')}
                </Text>
                <Text className="font-sans text-xs text-foreground-muted">
                  {t('vehicles.dashboard.thisMonth')}
                </Text>
                {driverRollup.map((entry) => (
                  <View
                    key={entry.driverId}
                    className="gap-3 rounded-2xl bg-background p-3"
                  >
                    <View className="flex-row flex-wrap items-center justify-between gap-2">
                      <Text className="font-sans-semibold text-base text-foreground">
                        {entry.name}
                      </Text>
                      <Text className="font-sans text-xs text-foreground-muted">
                        {t('maintenance.fleet.vehicles', {
                          count: entry.vehicles,
                        })}
                      </Text>
                    </View>
                    <View className="flex-row gap-3">
                      <View className="flex-1 gap-1">
                        <Text className="font-sans text-xs text-foreground-muted">
                          {t('maintenance.fleet.income')}
                        </Text>
                        <Text className="font-mono-semibold text-sm text-live">
                          {formatMoney(entry.periodIncome)}
                        </Text>
                      </View>
                      <View className="flex-1 gap-1">
                        <Text className="font-sans text-xs text-foreground-muted">
                          {t('maintenance.fleet.spend')}
                        </Text>
                        <Text className="font-mono-semibold text-sm text-amber">
                          {formatMoney(entry.periodSpend)}
                        </Text>
                      </View>
                    </View>
                  </View>
                ))}
              </View>
            ) : null
          }
          ListFooterComponent={
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('maintenance.drivers.add')}
              onPress={openAdd}
              className="mt-4 flex-row items-center justify-center gap-2 rounded-2xl bg-brand py-4 active:opacity-90"
            >
              <Ionicons name="add" size={20} color={palette.onBrand} />
              <Text className="font-sans-semibold text-base text-on-brand">
                {t('maintenance.drivers.add')}
              </Text>
            </Pressable>
          }
          ListEmptyComponent={
            <View className="items-center gap-2 px-8 py-24">
              <Ionicons
                name="people"
                size={40}
                color={palette.foregroundMuted}
              />
              <Text className="font-sans-semibold text-lg text-foreground">
                {t('maintenance.drivers.emptyTitle')}
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                {t('maintenance.drivers.emptyHint')}
              </Text>
            </View>
          }
          renderItem={({ item }) => {
            const status = licenseStatus(item.licenseExpiry, today);
            const count = usage[item.id] ?? 0;
            return (
              <SwipeableRow onDelete={() => void requestDelete(item)}>
                <Pressable
                  accessibilityRole="button"
                  onPress={() => setViewDriver(item)}
                  className="flex-row items-center gap-3 rounded-3xl border border-border bg-card p-4 active:opacity-80"
                >
                  <View className="h-11 w-11 items-center justify-center rounded-full bg-brand/15">
                    <Ionicons name="person" size={20} color={palette.brand} />
                  </View>
                  <View className="flex-1 gap-0.5">
                    <View className="flex-row items-center gap-2">
                      <Text
                        className={`font-sans-semibold text-base ${
                          item.isActive
                            ? 'text-foreground'
                            : 'text-foreground-muted'
                        }`}
                      >
                        {item.name}
                      </Text>
                      {!item.isActive ? (
                        <View className="rounded-full bg-background-elevated px-2 py-0.5">
                          <Text className="font-sans text-xs text-foreground-muted">
                            {t('maintenance.drivers.inactive')}
                          </Text>
                        </View>
                      ) : null}
                      {status === 'expired' || status === 'soon' ? (
                        <View
                          className={`rounded-full px-2 py-0.5 ${
                            status === 'expired'
                              ? 'bg-danger/15'
                              : 'bg-brand/15'
                          }`}
                        >
                          <Text
                            className={`font-sans text-xs ${
                              status === 'expired'
                                ? 'text-danger'
                                : 'text-brand'
                            }`}
                          >
                            {t(
                              status === 'expired'
                                ? 'maintenance.drivers.licenseExpired'
                                : 'maintenance.drivers.licenseSoon',
                            )}
                          </Text>
                        </View>
                      ) : null}
                    </View>
                    <Text className="font-sans text-xs text-foreground-muted">
                      {[item.phone, item.licenseNumber]
                        .filter(Boolean)
                        .join(' · ') || t('maintenance.drivers.noContact')}
                    </Text>
                    {item.licenseExpiry ? (
                      <Text className="font-mono text-xs text-foreground-muted">
                        {t('maintenance.drivers.expiryLabel', {
                          date: item.licenseExpiry,
                        })}
                      </Text>
                    ) : null}
                    {count > 0 ? (
                      <Text className="font-sans text-xs text-foreground-muted">
                        {t('maintenance.drivers.usageCount', { count })}
                      </Text>
                    ) : null}
                  </View>
                  <Ionicons
                    name="chevron-forward"
                    size={16}
                    color={palette.foregroundMuted}
                  />
                </Pressable>
              </SwipeableRow>
            );
          }}
        />
      )}

      <Modal
        visible={viewDriver != null}
        animationType="slide"
        onRequestClose={() => setViewDriver(null)}
      >
        <ThemeScope className="flex-1 bg-background">
          <SafeAreaView className="flex-1">
            <ScrollView contentContainerStyle={{ padding: 16, gap: 16 }}>
              <View className="flex-row items-center justify-between">
                <Text className="flex-1 font-sans-bold text-xl text-foreground">
                  {viewDriver?.name}
                </Text>
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={t('common.close')}
                  onPress={() => setViewDriver(null)}
                  className="h-11 w-11 items-center justify-center rounded-full bg-background-elevated"
                >
                  <Ionicons name="close" size={24} color={palette.foreground} />
                </Pressable>
              </View>
              <View className="gap-4 rounded-3xl border border-border bg-card p-4">
                <View className="h-14 w-14 items-center justify-center rounded-full bg-brand/15">
                  <Ionicons name="person" size={28} color={palette.brand} />
                </View>
                {viewDriver &&
                  [
                    [t('maintenance.drivers.name'), viewDriver.name],
                    [t('maintenance.drivers.phone'), viewDriver.phone],
                    [t('maintenance.drivers.email'), viewDriver.email],
                    [
                      t('maintenance.drivers.licenseNumber'),
                      viewDriver.licenseNumber,
                    ],
                    [
                      t('maintenance.drivers.licenseClass'),
                      viewDriver.licenseClass,
                    ],
                    [
                      t('maintenance.drivers.licenseExpiry'),
                      viewDriver.licenseExpiry,
                    ],
                    [
                      t('maintenance.drivers.active'),
                      viewDriver.isActive
                        ? t('maintenance.drivers.active')
                        : t('maintenance.drivers.inactive'),
                    ],
                    [t('maintenance.drivers.notes'), viewDriver.notes],
                  ].map(([label, value]) => (
                    <View
                      key={label}
                      className="gap-1 rounded-xl bg-background p-3"
                    >
                      <Text className="font-sans text-xs text-foreground-muted">
                        {label}
                      </Text>
                      <Text className="font-sans-medium text-base text-foreground">
                        {value || '—'}
                      </Text>
                    </View>
                  ))}
                <Text className="font-sans text-sm text-foreground-muted">
                  {t('maintenance.drivers.usageCount', {
                    count: viewDriver ? (usage[viewDriver.id] ?? 0) : 0,
                  })}
                </Text>
              </View>
              {can('edit') && (
                <Pressable
                  accessibilityRole="button"
                  onPress={() => {
                    if (viewDriver) {
                      openEdit(viewDriver);
                      setViewDriver(null);
                    }
                  }}
                  className="items-center rounded-2xl bg-brand py-4"
                >
                  <Text className="font-sans-semibold text-base text-on-brand">
                    {t('common.edit')}
                  </Text>
                </Pressable>
              )}
              {can('delete') && (
                <Pressable
                  accessibilityRole="button"
                  onPress={() => {
                    if (viewDriver) void requestDelete(viewDriver);
                  }}
                  className="items-center rounded-2xl border border-danger py-4"
                >
                  <Text className="font-sans-semibold text-base text-danger">
                    {t('common.delete')}
                  </Text>
                </Pressable>
              )}
            </ScrollView>
          </SafeAreaView>
        </ThemeScope>
      </Modal>

      <Modal
        visible={open}
        transparent
        animationType="fade"
        onRequestClose={() => setOpen(false)}
      >
        <ThemeScope className="flex-1">
          <KeyboardAvoidingView
            behavior={Platform.OS === 'ios' ? 'padding' : undefined}
            className="flex-1 justify-end"
          >
            <View className="max-h-[90%] rounded-t-3xl border border-border bg-card p-4">
              <View className="flex-row items-center justify-between pb-3">
                <Text className="font-sans-bold text-lg text-foreground">
                  {draft.id != null
                    ? t('maintenance.drivers.edit')
                    : t('maintenance.drivers.add')}
                </Text>
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={t('common.close')}
                  onPress={() => setOpen(false)}
                  className="h-9 w-9 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
                >
                  <Ionicons name="close" size={20} color={palette.foreground} />
                </Pressable>
              </View>
              <ScrollView
                keyboardShouldPersistTaps="handled"
                contentContainerStyle={{ gap: 3, paddingBottom: 8 }}
              >
                <FormField
                  label={t('maintenance.drivers.name')}
                  value={draft.name}
                  onChangeText={(text) =>
                    setDraft((prev) => ({ ...prev, name: text }))
                  }
                  placeholder={t('maintenance.drivers.namePlaceholder')}
                  autoCapitalize="words"
                />
                <FormField
                  label={t('maintenance.drivers.phone')}
                  value={draft.phone}
                  onChangeText={(text) =>
                    setDraft((prev) => ({ ...prev, phone: text }))
                  }
                  placeholder="+1 555 0100"
                  keyboardType="phone-pad"
                />
                <FormField
                  label={t('maintenance.drivers.email')}
                  value={draft.email}
                  onChangeText={(text) =>
                    setDraft((prev) => ({ ...prev, email: text }))
                  }
                  placeholder="driver@example.com"
                  keyboardType="email-address"
                  autoCapitalize="none"
                />
                <View className="flex-row gap-3">
                  <View className="flex-1">
                    <FormField
                      label={t('maintenance.drivers.licenseNumber')}
                      value={draft.licenseNumber}
                      onChangeText={(text) =>
                        setDraft((prev) => ({ ...prev, licenseNumber: text }))
                      }
                      placeholder="e.g. D1234567"
                      autoCapitalize="characters"
                      mono
                    />
                  </View>
                  <View className="flex-1">
                    <FormField
                      label={t('maintenance.drivers.licenseClass')}
                      value={draft.licenseClass}
                      onChangeText={(text) =>
                        setDraft((prev) => ({ ...prev, licenseClass: text }))
                      }
                      placeholder="e.g. C"
                      autoCapitalize="characters"
                      mono
                    />
                  </View>
                </View>
                <DateField
                  label={t('maintenance.drivers.licenseExpiry')}
                  value={draft.licenseExpiry}
                  onChange={(text) =>
                    setDraft((prev) => ({ ...prev, licenseExpiry: text }))
                  }
                />
                <FormField
                  label={t('maintenance.drivers.notes')}
                  value={draft.notes}
                  onChangeText={(text) =>
                    setDraft((prev) => ({ ...prev, notes: text }))
                  }
                  placeholder={t('maintenance.drivers.notesPlaceholder')}
                  multiline
                />
                <View className="flex-row items-center justify-between rounded-2xl border border-border bg-background px-4 py-3">
                  <Text className="font-sans text-base text-foreground">
                    {t('maintenance.drivers.active')}
                  </Text>
                  <Switch
                    value={draft.isActive}
                    onValueChange={(value) =>
                      setDraft((prev) => ({ ...prev, isActive: value }))
                    }
                    trackColor={{ false: palette.border, true: palette.brand }}
                    thumbColor={palette.foreground}
                  />
                </View>
              </ScrollView>
              <View className="mt-2 flex-row gap-2">
                <Pressable
                  accessibilityRole="button"
                  onPress={() => setOpen(false)}
                  className="flex-1 items-center rounded-2xl border border-border bg-background-elevated py-3.5 active:opacity-80"
                >
                  <Text className="font-sans-semibold text-sm text-foreground">
                    {t('common.cancel')}
                  </Text>
                </Pressable>
                <Pressable
                  accessibilityRole="button"
                  onPress={() => void handleSave()}
                  disabled={saving}
                  className="flex-1 items-center rounded-2xl bg-brand py-3.5 active:opacity-90"
                >
                  <Text className="font-sans-semibold text-sm text-on-brand">
                    {saving ? t('common.saving') : t('common.save')}
                  </Text>
                </Pressable>
              </View>
            </View>
          </KeyboardAvoidingView>
        </ThemeScope>
      </Modal>
    </SafeAreaView>
  );
}
