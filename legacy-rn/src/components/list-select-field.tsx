import { inputSurface } from '@/lib/input-surface';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useRef, useState } from 'react';
import { Pressable, Text, View } from 'react-native';

import {
  SearchAddPicker,
  pickerNameKey,
  type PickerOption,
} from '@/components/search-add-picker';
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
  onChange: (id: number | null, item?: ListItem) => void;
  onAdd?: (item: ListItem) => void;
  placeholder?: string;
  error?: string;
};

export function ListSelectField({
  label,
  listCategory,
  valueId,
  onChange,
  onAdd,
  placeholder,
  error,
}: ListSelectFieldProps) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const createdItem = useRef<ListItem | null>(null);
  const [open, setOpen] = useState(false);
  const [items, setItems] = useState<ListItem[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let active = true;
    getListItems(db, listCategory).then((list) => {
      if (active) {
        setItems(list);
        setLoading(false);
      }
    });
    return () => {
      active = false;
    };
  }, [db, listCategory, open]);

  function select(option: PickerOption) {
    const item =
      items.find((item) => String(item.id) === option.id) ??
      (String(createdItem.current?.id) === option.id
        ? createdItem.current
        : null);
    if (item) onChange(item.id, item);
  }

  async function create(name: string): Promise<PickerOption | null> {
    // Recheck the database: the list may have changed since the picker opened.
    const current = await getListItems(db, listCategory);
    const existing = current.find(
      (item) => pickerNameKey(item.name) === pickerNameKey(name),
    );
    const item = existing ?? (await addListItem(db, listCategory, name));
    if (!item) return null;
    setItems(await getListItems(db, listCategory));
    // Pass the item directly; parent name fields must not depend on a stale list.
    createdItem.current = item;
    if (!existing) onAdd?.(item);
    return { id: String(item.id), name: item.name };
  }

  const selectedName = items.find((item) => item.id === valueId)?.name;
  return (
    <View className="gap-1.5">
      <Text className="font-sans-medium text-sm text-foreground">{label}</Text>
      <Pressable
        accessibilityRole="button"
        accessibilityLabel={label}
        onPress={() => {
          setLoading(true);
          setOpen(true);
        }}
        className={`min-h-12 items-center gap-3 rounded-xl border py-2.5 pe-2.5 ps-4 ${inputSurface(error)}`}
      >
        <Text
          className={`flex-1 font-sans text-base ${selectedName ? 'text-foreground' : 'text-foreground-muted'}`}
          numberOfLines={1}
        >
          {selectedName ?? placeholder ?? t('common.listSelect.select')}
        </Text>
        <View className="h-9 w-9 items-center justify-center rounded-lg bg-brand">
          <Ionicons name="search-outline" size={19} color={palette.onBrand} />
        </View>
      </Pressable>
      {error ? (
        <Text className="font-sans text-xs text-danger">{error}</Text>
      ) : null}
      {open ? (
        <SearchAddPicker
          title={label}
          loading={loading}
          items={items.map((item) => ({
            id: String(item.id),
            name: item.name,
          }))}
          selectedIds={valueId == null ? [] : [String(valueId)]}
          onClose={() => setOpen(false)}
          onChoose={select}
          onConfirm={select}
          onCreate={create}
          onClear={() => {
            onChange(null);
            setOpen(false);
          }}
        />
      ) : null}
    </View>
  );
}
