import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState } from 'react';
import {
  ActivityIndicator,
  Alert,
  FlatList,
  Modal,
  Pressable,
  Text,
  TextInput,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { Fab } from '@/components/fab';
import { SwipeableRow } from '@/components/swipeable-row';
import { useAppTheme } from '@/context/settings';
import {
  addListItem,
  deleteListItem,
  getListItems,
  getUsageCounts,
  renameListItem,
  type ListCategory,
  type ListItem,
} from '@/db/lists';

function categoryIcon(category: ListCategory): keyof typeof Ionicons.glyphMap {
  switch (category) {
    case 'fuel_type':
      return 'water';
    case 'gas_station':
      return 'business';
    case 'service_type':
      return 'construct';
    case 'expense_category':
      return 'card';
    case 'payment_method':
      return 'wallet';
    case 'place':
      return 'location';
    case 'driver':
      return 'person';
    case 'cargo_type':
      return 'cube';
    case 'unit':
      return 'scale';
    case 'reason':
      return 'document-text';
  }
}

export default function ListEditorScreen() {
  const router = useRouter();
  const db = useSQLiteContext();
  const { palette } = useAppTheme();
  const params = useLocalSearchParams<{ category?: string; title?: string }>();
  const category = (params.category ?? 'fuel_type') as ListCategory;
  const title = params.title ?? 'List';

  const [items, setItems] = useState<ListItem[]>([]);
  const [usage, setUsage] = useState<Record<string, number>>({});
  const [loading, setLoading] = useState(true);
  const [editOpen, setEditOpen] = useState(false);
  const [editingId, setEditingId] = useState<number | null>(null);
  const [name, setName] = useState('');

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const list = await getListItems(db, category);
        const counts = await getUsageCounts(db, category);
        if (!active) return;
        setItems(list);
        setUsage(counts);
        setLoading(false);
      }
      load();
      return () => {
        active = false;
      };
    }, [db, category]),
  );

  function openAdd() {
    setEditingId(null);
    setName('');
    setEditOpen(true);
  }

  function openEdit(item: ListItem) {
    setEditingId(item.id);
    setName(item.name);
    setEditOpen(true);
  }

  async function handleSave() {
    const clean = name.trim();
    if (clean === '') {
      return;
    }
    if (editingId != null) {
      await renameListItem(db, editingId, clean);
    } else {
      await addListItem(db, category, clean);
    }
    setEditOpen(false);
    const list = await getListItems(db, category);
    const counts = await getUsageCounts(db, category);
    setItems(list);
    setUsage(counts);
  }

  function requestDelete(item: ListItem) {
    Alert.alert(
      'Delete',
      `Delete "${item.name}" from the ${title.toLowerCase()} list? Existing records keep their value.`,
      [
        { text: 'Cancel', style: 'cancel' },
        {
          text: 'Delete',
          style: 'destructive',
          onPress: async () => {
            await deleteListItem(db, item.id);
            const list = await getListItems(db, category);
            const counts = await getUsageCounts(db, category);
            setItems(list);
            setUsage(counts);
          },
        },
      ],
    );
  }

  function openRow(item: ListItem) {
    if (category === 'expense_category') {
      router.push({
        pathname: '/expense-report',
        params: { category: item.name },
      });
      return;
    }
    openEdit(item);
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-2xl text-foreground">{title}</Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel="Close"
          onPress={() => router.back()}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
        >
          <Ionicons name="close" size={22} color={palette.foreground} />
        </Pressable>
      </View>

      {loading ? (
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      ) : (
        <FlatList
          data={items}
          keyExtractor={(item) => String(item.id)}
          contentContainerStyle={{ padding: 16, paddingBottom: 120, gap: 12 }}
          ListEmptyComponent={
            <View className="items-center gap-2 px-8 py-24">
              <Ionicons
                name={categoryIcon(category)}
                size={40}
                color={palette.foregroundMuted}
              />
              <Text className="font-sans-semibold text-lg text-foreground">
                Nothing saved yet
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                Tap + to add an entry.
              </Text>
            </View>
          }
          renderItem={({ item }) => {
            const count = usage[item.name] ?? 0;
            return (
              <SwipeableRow onDelete={() => requestDelete(item)}>
                <Pressable
                  accessibilityRole="button"
                  onPress={() => openRow(item)}
                  className="flex-row items-center gap-3 rounded-2xl border border-border bg-card p-4 active:opacity-80"
                >
                  <View className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated">
                    <Ionicons
                      name={categoryIcon(category)}
                      size={18}
                      color={palette.brand}
                    />
                  </View>
                  <View className="flex-1">
                    <Text className="font-sans-medium text-base text-foreground">
                      {item.name}
                    </Text>
                    {category !== 'expense_category' ? (
                      <Text className="font-sans text-xs text-foreground-muted">
                        {count > 0
                          ? `${count} ${count === 1 ? 'record' : 'records'} use it`
                          : 'Not used yet'}
                      </Text>
                    ) : (
                      <Text className="font-sans text-xs text-foreground-muted">
                        Tap to open the report
                      </Text>
                    )}
                  </View>
                  {category === 'expense_category' ? (
                    <Ionicons
                      name="chevron-forward"
                      size={18}
                      color={palette.foregroundMuted}
                    />
                  ) : (
                    <Ionicons
                      name="pencil"
                      size={16}
                      color={palette.foregroundMuted}
                    />
                  )}
                </Pressable>
              </SwipeableRow>
            );
          }}
        />
      )}

      <Fab onPress={openAdd} />

      <Modal
        visible={editOpen}
        transparent
        animationType="fade"
        onRequestClose={() => setEditOpen(false)}
      >
        <View className="flex-1 items-center justify-center bg-black/60 px-6">
          <View className="w-full rounded-[20px] border border-border bg-card p-4">
            <Text className="pb-3 font-sans-bold text-lg text-foreground">
              {editingId != null ? 'Edit entry' : 'Add entry'}
            </Text>
            <TextInput
              value={name}
              onChangeText={setName}
              placeholder="Name"
              placeholderTextColor={palette.foregroundMuted}
              autoCapitalize="words"
              autoFocus
              className="rounded-2xl border border-border bg-background-elevated px-4 py-3 font-sans text-base text-foreground"
            />
            <View className="mt-4 flex-row gap-2">
              <Pressable
                accessibilityRole="button"
                onPress={() => setEditOpen(false)}
                className="flex-1 items-center rounded-xl border border-border bg-background-elevated py-3 active:opacity-80"
              >
                <Text className="font-sans-semibold text-sm text-foreground">
                  Cancel
                </Text>
              </Pressable>
              <Pressable
                accessibilityRole="button"
                onPress={handleSave}
                disabled={name.trim() === ''}
                className="flex-1 items-center rounded-xl bg-brand py-3 active:opacity-80"
              >
                <Text className="font-sans-semibold text-sm text-on-brand">
                  {editingId != null ? 'Save' : 'Add'}
                </Text>
              </Pressable>
            </View>
          </View>
        </View>
      </Modal>
    </SafeAreaView>
  );
}