import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useEffect, useState } from 'react';
import { Alert, Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { EmptyScreen } from '@/components/empty-screen';
import {
  itemDateTime,
  RecordTimeline,
  type TimelineItem,
} from '@/components/record-timeline';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import { deleteExpense, getExpenses, type Expense } from '@/db/expenses';
import { deleteFuelLog, getFuelLogs, type FuelLog } from '@/db/fuelLogs';
import {
  deleteMaintenance,
  getMaintenanceRecords,
  type MaintenanceRecord,
} from '@/db/maintenance';
import {
  deleteChecklistRun,
  getChecklistRuns,
  isChecklistComplete,
  type ChecklistRun,
} from '@/db/checklists';
import { getVehicles, type Vehicle } from '@/db/vehicles';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation, type AppTranslation } from '@/i18n/useAppTranslation';

function deleteLabel(item: TimelineItem, t: AppTranslation['t']): string {
  switch (item.kind) {
    case 'fuel':
      return t('maintenance.recordTypes.fuel');
    case 'expense':
      return t('maintenance.recordTypes.expense');
    case 'service':
      return t('maintenance.recordTypes.service');
    case 'checklist':
      return t('maintenance.recordTypes.checklist');
  }
}

export default function HistoryScreen() {
  const db = useSQLiteContext();
  const router = useRouter();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [fuelLogs, setFuelLogs] = useState<FuelLog[]>([]);
  const [expenses, setExpenses] = useState<Expense[]>([]);
  const [serviceRecords, setServiceRecords] = useState<MaintenanceRecord[]>([]);
  const [checklistRuns, setChecklistRuns] = useState<ChecklistRun[]>([]);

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
    const [logs, exp, maint, runs] = await Promise.all([
      getFuelLogs(db, vehicleId),
      getExpenses(db, vehicleId),
      getMaintenanceRecords(db, vehicleId),
      getChecklistRuns(db, vehicleId),
    ]);
    setFuelLogs(logs);
    setExpenses(exp);
    setServiceRecords(maint);
    setChecklistRuns(runs);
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
            if (item.kind === 'fuel') {
              await deleteFuelLog(db, item.log.id);
            } else if (item.kind === 'expense') {
              await deleteExpense(db, item.expense.id);
            } else if (item.kind === 'service') {
              await deleteMaintenance(db, item.record.id);
            } else {
              await deleteChecklistRun(db, item.run.id);
            }
            await reload();
          },
        },
      ],
    );
  }

  if (vehicles.length === 0) {
    return (
      <SafeAreaView edges={['top']} className="flex-1 bg-background">
        <EmptyScreen
          title={t('maintenance.history')}
          description={t('maintenance.addVehicleHint')}
        />
      </SafeAreaView>
    );
  }

  const items: TimelineItem[] = [
    ...fuelLogs.map((log) => ({ kind: 'fuel' as const, log })),
    ...expenses.map((expense) => ({ kind: 'expense' as const, expense })),
    ...serviceRecords.map((record) => ({
      kind: 'service' as const,
      record,
    })),
    ...checklistRuns
      .filter((run) => isChecklistComplete(run))
      .map((run) => ({ kind: 'checklist' as const, run })),
  ].sort((a, b) => itemDateTime(b).localeCompare(itemDateTime(a)));

  function openView(item: TimelineItem) {
    const id =
      item.kind === 'fuel'
        ? item.log.id
        : item.kind === 'expense'
          ? item.expense.id
          : item.kind === 'service'
            ? item.record.id
            : item.run.id;
    router.push({ pathname: '/log-view', params: { kind: item.kind, id: String(id) } });
  }

  function openEdit(item: TimelineItem) {
    if (item.kind === 'fuel') {
      router.push({
        pathname: '/fuel-log-form',
        params: { id: String(item.log.id) },
      });
    } else if (item.kind === 'expense') {
      router.push({
        pathname: '/expense-form',
        params: { id: String(item.expense.id) },
      });
    } else if (item.kind === 'service') {
      router.push({
        pathname: '/maintenance-form',
        params: { id: String(item.record.id) },
      });
    } else {
      router.push('/checklists');
    }
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="relative px-4 pb-6 pt-4">
        <View className="flex-row items-center justify-between">
          <Text className="font-sans-bold text-2xl text-foreground">{t('maintenance.history')}</Text>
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

      <ScrollView contentContainerClassName="pb-16">
        <View className="relative px-4">
          <VehicleDropdown
            vehicles={vehicles}
            selectedId={selectedId}
            onSelect={setSelectedId}
          />
          {items.length > 0 ? (
            <View className="pt-2">
              <RecordTimeline
                items={items}
                unit={
                  vehicles.find((v) => v.id === selectedId)?.odometerUnit
                }
                onPress={openEdit}
                onDelete={requestDelete}
                onView={openView}
              />
            </View>
          ) : (
            <View className="items-center gap-2 px-8 py-14">
              <Ionicons name="receipt-outline" size={40} color={palette.foregroundMuted} />
              <Text className="font-sans-semibold text-lg text-foreground">
                {t('maintenance.emptyHistoryTitle')}
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                {t('maintenance.emptyHistoryHint')}
              </Text>
            </View>
          )}
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}