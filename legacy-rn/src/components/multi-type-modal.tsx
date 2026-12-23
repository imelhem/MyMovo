import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useState } from 'react';
import {
  SearchAddPicker,
  pickerNameKey,
  type PickerOption,
} from '@/components/search-add-picker';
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

export function MultiTypeModal({
  visible,
  onClose,
  title,
  listCategory,
  selected,
  onToggle,
  onAdded,
  extraNames = [],
}: MultiTypeModalProps) {
  const db = useSQLiteContext();
  const [items, setItems] = useState<ListItem[]>([]);
  const [loading, setLoading] = useState(true);
  useEffect(() => {
    if (!visible) return;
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
  }, [visible, db, listCategory]);

  // Include historical/selected names even if they no longer exist in the list.
  const names = [
    ...new Map(
      [...items.map((item) => item.name), ...extraNames, ...selected].map(
        (name) => [pickerNameKey(name), name],
      ),
    ).values(),
  ];
  function confirm(item: PickerOption) {
    if (
      !selected.some((name) => pickerNameKey(name) === pickerNameKey(item.name))
    )
      onAdded(item.name);
  }
  async function create(name: string): Promise<PickerOption | null> {
    const current = await getListItems(db, listCategory);
    const existing = current.find(
      (item) => pickerNameKey(item.name) === pickerNameKey(name),
    );
    const item = existing ?? (await addListItem(db, listCategory, name));
    if (!item) return null;
    setItems(await getListItems(db, listCategory));
    return { id: pickerNameKey(item.name), name: item.name };
  }
  return visible ? (
    <SearchAddPicker
      title={title}
      multiple
      loading={loading}
      items={names.map((name) => ({ id: pickerNameKey(name), name }))}
      selectedIds={selected.map(pickerNameKey)}
      onClose={onClose}
      onChoose={(item) => onToggle(item.name)}
      onConfirm={confirm}
      onCreate={create}
    />
  ) : null;
}
