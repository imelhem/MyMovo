import MaterialCommunityIcons from '@expo/vector-icons/MaterialCommunityIcons';
import { SearchPanel } from '@/components/search-panel';
import {
  matchesTimelineItem,
  oneYearAgoISO,
  rangeBounds,
  toISODateLocal,
  type RangeKey,
} from '@/utils/record-filter';
import {
  ACTIVITY_KINDS,
  activityDate,
  loadActivity,
  deleteActivity,
  activityEditRoute,
  activityViewRoute,
} from '@/db/activity';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useEffect, useState } from 'react';
import { Alert, Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { EmptyScreen } from '@/components/empty-screen';
import {
  RecordTimeline,
  type TimelineItem,
} from '@/components/record-timeline';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import { getVehicles, type Vehicle } from '@/db/vehicles';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import { useAppTheme } from '@/context/settings';
import {
  useAppTranslation,
  type AppTranslation,
} from '@/i18n/useAppTranslation';

function deleteLabel(item: TimelineItem, t: AppTranslation['t']): string {
  return t(`maintenance.recordTypes.${item.kind}`);
}

export default function HistoryScreen() {
  const db = useSQLiteContext();
  const router = useRouter();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [items, setItems] = useState<TimelineItem[]>([]);
  const [searchOpen, setSearchOpen] = useState(false);
  const [query, setQuery] = useState('');
  const [typeFilter, setTypeFilter] = useState<'all' | TimelineItem['kind']>(
    'all',
  );
  const [range, setRange] = useState<RangeKey>('all');
  const [customStart, setCustomStart] = useState(oneYearAgoISO);
  const [customEnd, setCustomEnd] = useState(() => toISODateLocal(new Date()));
  const bounds = rangeBounds(range, customStart.trim(), customEnd.trim());
  const typeFiltered = items.filter(
    (item) =>
      (typeFilter === 'all' || item.kind === typeFilter) &&
      (!bounds ||
        (activityDate(item) >= bounds.from && activityDate(item) <= bounds.to)),
  );
  const visibleItems = typeFiltered.filter(
    (item) => !query.trim() || matchesTimelineItem(item, query),
  );
  const filtering = !!query.trim() || typeFilter !== 'all' || range !== 'all';
  function toggleSearch() {
    if (searchOpen) {
      setQuery('');
      setTypeFilter('all');
      setRange('all');
      setCustomStart(oneYearAgoISO());
      setCustomEnd(toISODateLocal(new Date()));
    }
    setSearchOpen(!searchOpen);
  }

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
        if (!active) return;
        setSelectedId(
          lastId != null && list.some((v) => v.id === lastId)
            ? lastId
            : (list[0]?.id ?? null),
        );
      }
      load();
      return () => {
        active = false;
      };
    }, [db]),
  );

  const reload = useCallback(async () => {
    const vehicleId = selectedId;
    if (vehicleId == null) return;
    setItems(await loadActivity(db, vehicleId));
  }, [db, selectedId]);

  useFocusEffect(
    useCallback(() => {
      reload();
    }, [reload]),
  );

  function requestDelete(item: TimelineItem) {
    const label = deleteLabel(item, t);
    Alert.alert(
      t('common.dialog.deleteRecordTitle'),
      t('common.dialog.deleteRecordMessage', { type: label }),
      [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t('common.delete'),
          style: 'destructive',
          onPress: async () => {
            await deleteActivity(db, item);
            await reload();
          },
        },
      ],
    );
  }

  if (vehicles.length === 0) {
    return (
      <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
        <EmptyScreen
          title={t('maintenance.history')}
          description={t('maintenance.addVehicleHint')}
        />
      </SafeAreaView>
    );
  }

  function openView(item: TimelineItem) {
    router.push(activityViewRoute(item));
  }

  function openEdit(item: TimelineItem) {
    router.push(activityEditRoute(item));
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="relative px-4 pb-6 pt-4">
        <View className="flex-row items-center justify-between">
          <Text className="font-sans-bold text-2xl text-foreground">
            {t('maintenance.history')}
          </Text>
          <View className="flex-row gap-2">
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t(
                searchOpen
                  ? 'common.search.closeSearch'
                  : 'common.search.searchRecords',
              )}
              onPress={toggleSearch}
              className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
            >
              <Ionicons
                name={searchOpen ? 'close' : 'search'}
                size={22}
                color={searchOpen ? palette.brand : palette.foreground}
              />
            </Pressable>
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('common.close')}
              onPress={() => router.back()}
              className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
            >
              <Ionicons name="close" size={22} color={palette.foreground} />
            </Pressable>
          </View>
        </View>
      </View>

      <ScrollView contentContainerClassName="pb-16">
        <View className="relative px-4">
          <VehicleDropdown
            vehicles={vehicles}
            selectedId={selectedId}
            onSelect={setSelectedId}
          />
          {searchOpen && (
            <SearchPanel
              query={query}
              onQuery={setQuery}
              typeOptions={[
                {
                  key: 'all',
                  label: t('maintenance.reports.filterAll', {
                    count: items.length,
                  }),
                },
                ...ACTIVITY_KINDS.map((kind) => ({
                  key: kind,
                  label: `${t(`maintenance.recordTypes.${kind}`)} (${items.filter((item) => item.kind === kind).length})`,
                })),
              ]}
              typeFilter={typeFilter}
              onTypeFilter={(key) => setTypeFilter(key as typeof typeFilter)}
              range={range}
              onRange={setRange}
              customStart={customStart}
              onCustomStart={setCustomStart}
              customEnd={customEnd}
              onCustomEnd={setCustomEnd}
              totalText={t('maintenance.reports.showing', {
                shown: visibleItems.length,
                total: typeFiltered.length,
              })}
            />
          )}
          {visibleItems.length > 0 ? (
            <View className="pt-2">
              <RecordTimeline
                items={visibleItems}
                adPlacement={{ offset: 0, total: visibleItems.length }}
                recapItems={items}
                showMonthlyRecaps={!filtering}
                unit={vehicles.find((v) => v.id === selectedId)?.odometerUnit}
                onPress={openEdit}
                onDelete={requestDelete}
                onView={openView}
              />
            </View>
          ) : (
            <View className="items-center gap-2 px-8 py-14">
              {searchOpen ? (
                <View className="mb-3 items-center gap-2">
                  <View className="rounded-2xl bg-amber/10 p-4">
                    <MaterialCommunityIcons
                      name="boom-gate"
                      size={72}
                      color={palette.amber}
                    />
                  </View>
                  <View className="h-8 w-16 items-center rounded-b-xl bg-background-elevated">
                    <View className="h-3 w-1 bg-foreground-muted/40" />
                    <View className="mt-2 h-3 w-1 bg-foreground-muted/40" />
                  </View>
                </View>
              ) : (
                <Ionicons
                  name="receipt-outline"
                  size={40}
                  color={palette.foregroundMuted}
                />
              )}

              <Text className="font-sans-semibold text-lg text-foreground">
                {t(
                  searchOpen
                    ? 'common.search.noMatches'
                    : 'maintenance.emptyHistoryTitle',
                )}
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                {t(
                  searchOpen
                    ? 'maintenance.reports.tryDifferentSearch'
                    : 'maintenance.emptyHistoryHint',
                )}
              </Text>
            </View>
          )}
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}
