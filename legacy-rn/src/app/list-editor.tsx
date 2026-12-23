import { fuelTypeLabel } from '@/utils/format';
import { VEHICLE_FUEL_TYPES } from '@/db/vehicles';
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
import { ThemeScope } from '@/components/theme-scope';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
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
    case 'charging_network':
      return 'flash';
    case 'service_type':
      return 'construct';
    case 'expense_category':
      return 'card';
    case 'income_source':
      return 'cash';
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
  const { t, isRTL } = useAppTranslation();
  const params = useLocalSearchParams<{ category?: string; title?: string }>();
  const category = (params.category ?? 'fuel_type') as ListCategory;
  const fixed = category === 'fuel_type';
  const title =
    params.title ??
    t(`maintenance.manageData.categories.${category}`, {
      defaultValue: t('maintenance.listEditor.list'),
    });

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
        setItems(
          category === 'fuel_type'
            ? VEHICLE_FUEL_TYPES.map((name, index) => ({
                id: -(index + 1),
                category: 'fuel_type' as const,
                name,
                createdAt: '',
              }))
            : list,
        );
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
    if (fixed) return;
    setEditingId(null);
    setName('');
    setEditOpen(true);
  }

  function openEdit(item: ListItem) {
    if (fixed) return;
    setEditingId(item.id);
    setName(item.name);
    setEditOpen(true);
  }

  async function handleSave() {
    if (fixed) return;
    const clean = name.trim();
    if (clean === '') {
      return;
    }
    if (editingId != null) {
      await renameListItem(db, editingId, clean, category);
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
    if (fixed) return;
    Alert.alert(
      t('common.dialog.deleteEntryTitle'),
      t('common.dialog.deleteEntryMessage', {
        name: item.name,
        list: title.toLowerCase(),
      }),
      [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t('common.delete'),
          style: 'destructive',
          onPress: async () => {
            await deleteListItem(db, item.id, category);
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
    if (fixed) return;
    if (category === 'expense_category') {
      // Was `/expense-report?category=…`. The Reports Center now owns that
      // behaviour, so the deep link survives the screen's retirement.
      router.push({
        pathname: '/reports',
        params: { tab: 'expense', category: item.name },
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
          accessibilityLabel={t('common.close')}
          onPress={() => router.back()}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
        >
          <Ionicons name="close" size={22} color={palette.foreground} />
        </Pressable>
      </View>

      {fixed && (
        <Text className="px-4 pb-3 font-sans text-sm text-foreground-muted">
          {t('maintenance.manageData.fixedFuelTypes')}
        </Text>
      )}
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
                {t('maintenance.listEditor.emptyTitle')}
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                {t('maintenance.listEditor.emptyHint')}
              </Text>
            </View>
          }
          renderItem={({ item }) => {
            const count = usage[item.name] ?? 0;
            return (
              <SwipeableRow
                disabled={fixed}
                onDelete={() => requestDelete(item)}
              >
                <Pressable
                  accessibilityRole={fixed ? 'text' : 'button'}
                  disabled={fixed}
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
                      {fixed ? fuelTypeLabel(item.name) : item.name}
                    </Text>
                    {category !== 'expense_category' ? (
                      <Text className="font-sans text-xs text-foreground-muted">
                        {count > 0
                          ? t('maintenance.listEditor.usedCount', { count })
                          : t('maintenance.listEditor.notUsed')}
                      </Text>
                    ) : (
                      <Text className="font-sans text-xs text-foreground-muted">
                        {t('maintenance.listEditor.tapToReport')}
                      </Text>
                    )}
                  </View>
                  {category === 'expense_category' ? (
                    <Ionicons
                      name={isRTL ? 'chevron-back' : 'chevron-forward'}
                      size={18}
                      color={palette.foregroundMuted}
                    />
                  ) : !fixed ? (
                    <Ionicons
                      name="pencil"
                      size={16}
                      color={palette.foregroundMuted}
                    />
                  ) : null}
                </Pressable>
              </SwipeableRow>
            );
          }}
        />
      )}

      {!fixed && <Fab onPress={openAdd} />}

      <Modal
        visible={editOpen}
        transparent
        animationType="fade"
        onRequestClose={() => setEditOpen(false)}
      >
        <ThemeScope className="flex-1">
          <View className="flex-1 items-center justify-center bg-black/60 px-6">
            <View className="w-full rounded-[20px] border border-border bg-card p-4">
              <Text className="pb-3 font-sans-bold text-lg text-foreground">
                {editingId != null
                  ? t('maintenance.listEditor.editEntry')
                  : t('maintenance.listEditor.addEntry')}
              </Text>
              <TextInput
                value={name}
                onChangeText={setName}
                placeholder={t('maintenance.listEditor.name')}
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
                    {t('common.cancel')}
                  </Text>
                </Pressable>
                <Pressable
                  accessibilityRole="button"
                  onPress={handleSave}
                  disabled={name.trim() === ''}
                  className="flex-1 items-center rounded-xl bg-brand py-3 active:opacity-80"
                >
                  <Text className="font-sans-semibold text-sm text-on-brand">
                    {editingId != null
                      ? t('maintenance.checklists.save')
                      : t('maintenance.checklists.add')}
                  </Text>
                </Pressable>
              </View>
            </View>
          </View>
        </ThemeScope>
      </Modal>
    </SafeAreaView>
  );
}
