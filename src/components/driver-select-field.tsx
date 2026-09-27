import Ionicons from '@expo/vector-icons/Ionicons';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useState } from 'react';
import {
  Modal,
  Pressable,
  ScrollView,
  Text,
  TextInput,
  View,
} from 'react-native';

import { ThemeScope } from '@/components/theme-scope';
import { useAppTheme } from '@/context/settings';
import { createDriver, getDrivers, type Driver } from '@/db/drivers';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type DriverSelectFieldProps = {
  label: string;
  value: number[];
  onChange: (ids: number[]) => void;
  placeholder?: string;
  /** Route pushed from the modal, e.g. the drivers manager. */
  manageRoute?: string;
};

/**
 * Many-to-many driver picker for a vehicle. A vehicle can be shared by
 * several drivers (shifts, crews), so this field holds a list of driver ids
 * backed by the real `drivers` table — not the legacy `data_lists` entries.
 */
export function DriverSelectField({
  label,
  value,
  onChange,
  placeholder,
  manageRoute,
}: DriverSelectFieldProps) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const [open, setOpen] = useState(false);
  const [drivers, setDrivers] = useState<Driver[]>([]);
  const [query, setQuery] = useState('');
  const [newName, setNewName] = useState('');

  useEffect(() => {
    let active = true;
    getDrivers(db).then((list) => {
      if (active) {
        setDrivers(list);
      }
    });
    return () => {
      active = false;
    };
  }, [db, open]);

  const selected = drivers.filter((d) => value.includes(d.id));
  const visible =
    query.trim() === ''
      ? drivers
      : drivers.filter((d) =>
          `${d.name} ${d.licenseNumber ?? ''}`
            .toLowerCase()
            .includes(query.trim().toLowerCase()),
        );

  function toggle(id: number) {
    onChange(
      value.includes(id) ? value.filter((v) => v !== id) : [...value, id],
    );
  }

  async function handleAdd() {
    const name = newName.trim().replace(/\s+/g, ' ');
    if (name === '') {
      return;
    }
    const existing = drivers.find(
      (d) => d.name.toLowerCase() === name.toLowerCase(),
    );
    if (existing) {
      toggle(existing.id);
      setNewName('');
      return;
    }
    const created = await createDriver(db, { name });
    if (created) {
      const list = await getDrivers(db);
      setDrivers(list);
      onChange([...value, created.id]);
    }
    setNewName('');
  }

  const summary =
    selected.length === 0
      ? (placeholder ?? t('maintenance.drivers.assignPlaceholder'))
      : selected.length === 1
        ? selected[0].name
        : t('maintenance.drivers.assignedCount', { count: selected.length });

  return (
    <View className="gap-1.5">
      <Text className="font-sans-medium text-sm text-foreground">{label}</Text>
      <Pressable
        accessibilityRole="button"
        accessibilityLabel={label}
        onPress={() => {
          setQuery('');
          setOpen(true);
        }}
        className="flex-row items-center gap-3 rounded-2xl border border-border bg-card py-2.5 pe-2.5 ps-4 active:opacity-80"
      >
        <Ionicons name="people" size={18} color={palette.brand} />
        <Text
          className={`flex-1 font-sans text-base ${
            selected.length > 0 ? 'text-foreground' : 'text-foreground-muted'
          }`}
          numberOfLines={1}
        >
          {summary}
        </Text>
        {selected.length > 1 ? (
          <View className="rounded-full bg-brand/15 px-2 py-0.5">
            <Text
              className="font-mono-semibold text-[11px]"
              style={{ color: palette.brand }}
            >
              {selected.length}
            </Text>
          </View>
        ) : null}
        <View className="h-9 w-9 items-center justify-center rounded-full bg-brand">
          <Ionicons name="add" size={22} color={palette.onBrand} />
        </View>
      </Pressable>
      {selected.length > 0 ? (
        <View className="flex-row flex-wrap gap-2 pt-0.5">
          {selected.map((driver) => (
            <Pressable
              key={driver.id}
              accessibilityRole="button"
              accessibilityLabel={t('maintenance.drivers.removeAssignment', {
                name: driver.name,
              })}
              onPress={() => toggle(driver.id)}
              className="flex-row items-center gap-1.5 rounded-full border border-border bg-background-elevated px-2.5 py-1 active:opacity-80"
            >
              <Text className="font-sans-medium text-xs text-foreground">
                {driver.name}
              </Text>
              <Ionicons
                name="close"
                size={12}
                color={palette.foregroundMuted}
              />
            </Pressable>
          ))}
        </View>
      ) : null}

      <Modal
        visible={open}
        transparent
        animationType="fade"
        onRequestClose={() => setOpen(false)}
      >
        <ThemeScope className="flex-1">
          <View className="flex-1 items-center justify-center bg-black/60 px-6">
            <View className="max-h-[80%] w-full rounded-[20px] border border-border bg-card p-4">
              <View className="flex-row items-center justify-between pb-3">
                <Text className="font-sans-bold text-lg text-foreground">
                  {t('maintenance.drivers.assign')}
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

              {drivers.length > 5 ? (
                <View className="mb-2 flex-row items-center gap-2 rounded-2xl border border-border bg-background px-3 py-1">
                  <Ionicons
                    name="search"
                    size={18}
                    color={palette.foregroundMuted}
                  />
                  <TextInput
                    value={query}
                    onChangeText={setQuery}
                    placeholder={t('vehicles.dropdown.searchCars')}
                    placeholderTextColor={palette.foregroundMuted}
                    className="flex-1 py-2 font-sans text-base text-foreground"
                  />
                </View>
              ) : null}

              <ScrollView className="max-h-72">
                {visible.length === 0 ? (
                  <Text className="py-6 text-center font-sans text-sm text-foreground-muted">
                    {t('maintenance.drivers.emptyTitle')}
                  </Text>
                ) : null}
                {visible.map((driver) => {
                  const checked = value.includes(driver.id);
                  return (
                    <Pressable
                      key={driver.id}
                      accessibilityRole="checkbox"
                      accessibilityState={{ checked }}
                      onPress={() => toggle(driver.id)}
                      className="flex-row items-center gap-3 rounded-2xl px-2 py-3 active:opacity-70"
                    >
                      <View
                        className={`h-6 w-6 items-center justify-center rounded-md border-2 ${
                          checked ? 'border-brand bg-brand' : 'border-border'
                        }`}
                      >
                        {checked ? (
                          <Ionicons
                            name="checkmark"
                            size={16}
                            color={palette.onBrand}
                          />
                        ) : null}
                      </View>
                      <View className="flex-1">
                        <Text className="font-sans-medium text-base text-foreground">
                          {driver.name}
                        </Text>
                        <Text className="font-sans text-sm text-foreground-muted">
                          {driver.licenseNumber ??
                            driver.phone ??
                            t('maintenance.drivers.noContact')}
                        </Text>
                      </View>
                      {!driver.isActive ? (
                        <View className="rounded-full bg-background-elevated px-2 py-0.5">
                          <Text className="font-sans text-xs text-foreground-muted">
                            {t('maintenance.drivers.inactive')}
                          </Text>
                        </View>
                      ) : null}
                    </Pressable>
                  );
                })}
              </ScrollView>

              <View className="mt-2 flex-row gap-2 border-t border-dashed border-border pt-3">
                <TextInput
                  value={newName}
                  onChangeText={setNewName}
                  placeholder={t('maintenance.drivers.namePlaceholder')}
                  placeholderTextColor={palette.foregroundMuted}
                  onSubmitEditing={() => void handleAdd()}
                  className="flex-1 rounded-2xl border border-border bg-background-elevated px-3 py-2.5 font-sans text-base text-foreground"
                />
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={t('maintenance.drivers.add')}
                  onPress={() => void handleAdd()}
                  className="items-center justify-center rounded-2xl bg-brand px-4 active:opacity-90"
                >
                  <Ionicons name="add" size={20} color={palette.onBrand} />
                </Pressable>
              </View>
              {manageRoute ? (
                <Pressable
                  accessibilityRole="button"
                  onPress={() => {
                    setOpen(false);
                  }}
                  className="mt-1 flex-row items-center justify-center gap-2 py-2 active:opacity-70"
                >
                  <Ionicons
                    name="people"
                    size={16}
                    color={palette.foregroundMuted}
                  />
                  <Text className="font-sans-medium text-sm text-foreground-muted">
                    {t('maintenance.drivers.title')}
                  </Text>
                </Pressable>
              ) : null}
            </View>
          </View>
        </ThemeScope>
      </Modal>
    </View>
  );
}
