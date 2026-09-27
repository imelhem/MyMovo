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
import { useAppTranslation } from '@/i18n/useAppTranslation';
import {
  addListItem,
  getListItems,
  type ListCategory,
  type ListItem,
} from '@/db/lists';

type ListSelectFieldProps = {
  label: string;
  listCategory: ListCategory;
  valueId: number | null;
  onChange: (id: number | null) => void;
  placeholder?: string;
  error?: string;
};

/**
 * Single-select field backed by a data_lists category. Opens a modal with
 * the full list, inline add-new, and a clear option — the same sub-list
 * behavior used by the expense/service type pickers.
 */
export function ListSelectField({
  label,
  listCategory,
  valueId,
  onChange,
  placeholder,
  error,
}: ListSelectFieldProps) {
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
  const db = useSQLiteContext();
  const [open, setOpen] = useState(false);
  const [items, setItems] = useState<ListItem[]>([]);
  const [newName, setNewName] = useState('');

  async function refresh() {
    const list = await getListItems(db, listCategory);
    setItems(list);
    return list;
  }

  useEffect(() => {
    let active = true;
    getListItems(db, listCategory).then((list) => {
      if (active) {
        setItems(list);
      }
    });
    return () => {
      active = false;
    };
  }, [db, listCategory]);

  function openPicker() {
    setNewName('');
    void refresh();
    setOpen(true);
  }

  async function handleAdd() {
    const clean = newName.trim().replace(/\s+/g, ' ');
    if (clean === '') {
      return;
    }
    const existing = items.find(
      (i) => i.name.toLowerCase() === clean.toLowerCase(),
    );
    if (existing) {
      onChange(existing.id);
      setNewName('');
      setOpen(false);
      return;
    }
    const created = await addListItem(db, listCategory, clean);
    const list = await refresh();
    setNewName('');
    if (created) {
      onChange(created.id);
      setOpen(false);
    } else {
      const fallback = list.find(
        (i) => i.name.toLowerCase() === clean.toLowerCase(),
      );
      if (fallback) {
        onChange(fallback.id);
        setOpen(false);
      }
    }
  }

  const selectedName = items.find((i) => i.id === valueId)?.name ?? null;

  return (
    <View className="gap-1.5">
      <Text className="font-sans-medium text-sm text-foreground">{label}</Text>
      <Pressable
        accessibilityRole="button"
        onPress={openPicker}
        className={`flex-row items-center gap-3 rounded-2xl border bg-card py-2.5 ${
          isRTL ? 'pl-2.5 pr-4' : 'pl-4 pr-2.5'
        } ${error ? 'border-danger' : 'border-border'}`}
      >
        <Text
          className={`flex-1 font-sans text-base ${
            selectedName ? 'text-foreground' : 'text-foreground-muted'
          }`}
          numberOfLines={1}
        >
          {selectedName ?? placeholder ?? t('common.listSelect.select')}
        </Text>
        <View className="h-9 w-9 items-center justify-center rounded-full bg-brand">
          <Ionicons name="add" size={22} color={palette.onBrand} />
        </View>
      </Pressable>
      {error ? (
        <Text className="font-sans text-xs text-danger">{error}</Text>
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
                  {label}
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
              <View className="flex-row gap-2 pb-3">
                <TextInput
                  value={newName}
                  onChangeText={setNewName}
                  placeholder={t('common.listSelect.addNew')}
                  placeholderTextColor={palette.foregroundMuted}
                  autoCapitalize="words"
                  returnKeyType="done"
                  onSubmitEditing={() => void handleAdd()}
                  className="flex-1 rounded-2xl border border-border bg-background px-4 py-3 font-sans text-base text-foreground"
                />
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={t('common.listSelect.addNewFor', {
                    label,
                  })}
                  onPress={() => void handleAdd()}
                  className="w-12 items-center justify-center rounded-2xl bg-brand active:opacity-90"
                >
                  <Ionicons name="add" size={22} color={palette.onBrand} />
                </Pressable>
              </View>
              <ScrollView
                nestedScrollEnabled
                keyboardShouldPersistTaps="handled"
                contentContainerStyle={{ gap: 4, paddingBottom: 4 }}
              >
                {valueId != null ? (
                  <Pressable
                    accessibilityRole="button"
                    onPress={() => {
                      onChange(null);
                      setOpen(false);
                    }}
                    className="flex-row items-center gap-3 rounded-2xl px-3 py-3 active:bg-background-elevated"
                  >
                    <Ionicons
                      name="close-circle-outline"
                      size={22}
                      color={palette.foregroundMuted}
                    />
                    <Text className="flex-1 font-sans text-base text-foreground-muted">
                      {t('common.listSelect.clearSelection')}
                    </Text>
                  </Pressable>
                ) : null}
                {items.map((item) => {
                  const active = item.id === valueId;
                  return (
                    <Pressable
                      key={item.id}
                      accessibilityRole="radio"
                      accessibilityState={{ selected: active }}
                      onPress={() => {
                        onChange(active ? null : item.id);
                        setOpen(false);
                      }}
                      className="flex-row items-center gap-3 rounded-2xl px-3 py-3 active:bg-background-elevated"
                    >
                      <View
                        className={`h-6 w-6 items-center justify-center rounded-full border ${
                          active ? 'border-brand bg-brand' : 'border-border'
                        }`}
                      >
                        {active ? (
                          <Ionicons
                            name="checkmark"
                            size={14}
                            color={palette.onBrand}
                          />
                        ) : null}
                      </View>
                      <Text
                        className={`flex-1 text-base ${
                          active
                            ? 'font-sans-semibold text-foreground'
                            : 'font-sans text-foreground'
                        }`}
                      >
                        {item.name}
                      </Text>
                    </Pressable>
                  );
                })}
              </ScrollView>
              <Pressable
                accessibilityRole="button"
                onPress={() => setOpen(false)}
                className="mt-3 items-center rounded-2xl bg-brand py-3.5 active:opacity-90"
              >
                <Text className="font-sans-semibold text-base text-on-brand">
                  {t('common.listSelect.done')}
                </Text>
              </Pressable>
            </View>
          </View>
        </ThemeScope>
      </Modal>
    </View>
  );
}
