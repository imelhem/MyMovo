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

type MultiTypeModalProps = {
  visible: boolean;
  onClose: () => void;
  title: string;
  listCategory: ListCategory;
  selected: string[];
  onToggle: (name: string) => void;
  onAdded: (name: string) => void;
  extraNames?: string[];
};

/**
 * Multi-select type picker with inline add-new. Shared by the expense-type
 * and service-type pickers so both lists behave identically.
 */
export function MultiTypeModal({
  visible,
  onClose,
  title,
  listCategory,
  selected,
  onToggle,
  onAdded,
  extraNames,
}: MultiTypeModalProps) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const [items, setItems] = useState<ListItem[]>([]);
  const [newName, setNewName] = useState('');

  async function refresh(): Promise<ListItem[]> {
    const list = await getListItems(db, listCategory);
    setItems(list);
    return list;
  }

  useEffect(() => {
    if (!visible) {
      return;
    }
    let active = true;
    getListItems(db, listCategory).then((list) => {
      if (active) {
        setItems(list);
      }
    });
    return () => {
      active = false;
    };
  }, [visible, db, listCategory]);

  function handleClose() {
    setNewName('');
    onClose();
  }

  async function handleAdd() {
    const clean = newName.trim().replace(/\s+/g, ' ');
    if (clean === '') {
      return;
    }
    const existing =
      items.find((i) => i.name.toLowerCase() === clean.toLowerCase()) ??
      (extraNames ?? [])
        .filter((n) => n.toLowerCase() === clean.toLowerCase())
        .map((n) => ({ name: n }) as ListItem)[0];
    if (existing) {
      onAdded(existing.name);
      setNewName('');
      return;
    }
    const created = await addListItem(db, listCategory, clean);
    await refresh();
    setNewName('');
    onAdded(created?.name ?? clean);
  }

  const names = [
    ...items.map((i) => i.name),
    ...(extraNames ?? []).filter(
      (n) => !items.some((i) => i.name.toLowerCase() === n.toLowerCase()),
    ),
  ];

  return (
    <Modal
      visible={visible}
      transparent
      animationType="fade"
      onRequestClose={handleClose}
    >
      <ThemeScope className="flex-1">
        <View className="flex-1 items-center justify-center bg-black/60 px-6">
          <View className="max-h-[80%] w-full rounded-[20px] border border-border bg-card p-4">
            <View className="flex-row items-center justify-between pb-3">
              <View>
                <Text className="font-sans-bold text-lg text-foreground">
                  {title}
                </Text>
                <Text className="font-sans text-xs text-foreground-muted">
                  {selected.length > 0
                    ? t('common.listSelect.selectedCount', {
                        count: selected.length,
                      })
                    : t('common.listSelect.tapToSelect')}
                </Text>
              </View>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('common.close')}
                onPress={handleClose}
                className="h-9 w-9 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
              >
                <Ionicons name="close" size={20} color={palette.foreground} />
              </Pressable>
            </View>
            <View className="flex-row gap-2 pb-3">
              <TextInput
                value={newName}
                onChangeText={setNewName}
                placeholder={t('common.listSelect.addNewType')}
                placeholderTextColor={palette.foregroundMuted}
                autoCapitalize="words"
                returnKeyType="done"
                onSubmitEditing={() => void handleAdd()}
                className="flex-1 rounded-2xl border border-border bg-background px-4 py-3 font-sans text-base text-foreground"
              />
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('common.listSelect.addNewType')}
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
              {names.map((name) => {
                const active = selected.some(
                  (c) => c.toLowerCase() === name.toLowerCase(),
                );
                return (
                  <Pressable
                    key={name}
                    accessibilityRole="checkbox"
                    accessibilityState={{ checked: active }}
                    onPress={() => onToggle(name)}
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
                      {name}
                    </Text>
                  </Pressable>
                );
              })}
            </ScrollView>
            <Pressable
              accessibilityRole="button"
              onPress={handleClose}
              className="mt-3 items-center rounded-2xl bg-brand py-3.5 active:opacity-90"
            >
              <Text className="font-sans-semibold text-base text-on-brand">
                {t('common.done')}
                {selected.length > 0 ? ` (${selected.length})` : ''}
              </Text>
            </Pressable>
          </View>
        </View>
      </ThemeScope>
    </Modal>
  );
}
