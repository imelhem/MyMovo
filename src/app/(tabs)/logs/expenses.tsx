import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useEffect, useState } from 'react';
import { ActivityIndicator, FlatList, Text, View } from 'react-native';

import { ExpenseCard } from '@/components/expense-card';
import { LogsScaffold } from '@/components/logs-scaffold';
import { SwipeableRow } from '@/components/swipeable-row';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { deleteExpense, getExpenses, type Expense } from '@/db/expenses';
import { getVehicles, type Vehicle } from '@/db/vehicles';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';

export default function ExpensesScreen() {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const router = useRouter();
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedVehicleId, setSelectedVehicleId] = useState<number | null>(
    null,
  );
  const [expenses, setExpenses] = useState<Expense[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (selectedVehicleId != null) {
      void setLastVehicleId(db, selectedVehicleId);
    }
  }, [db, selectedVehicleId]);

  function handleSelectVehicle(id: number) {
    setSelectedVehicleId(id);
    void setLastVehicleId(db, id);
  }

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const list = await getVehicles(db);
        if (!active) return;
        setVehicles(list);
        const primary = list[0] ?? null;
        const last = await getLastVehicleId(db);
        if (!active) return;
        setSelectedVehicleId(
          last != null && list.some((v) => v.id === last)
            ? last
            : (primary?.id ?? null),
        );
        setLoading(false);
      }
      load();
      return () => {
        active = false;
      };
    }, [db]),
  );

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const vehicleId = selectedVehicleId;
        if (vehicleId == null) {
          return;
        }
        const list = await getExpenses(db, vehicleId);
        if (active) {
          setExpenses(list);
        }
      }
      load();
      return () => {
        active = false;
      };
    }, [db, selectedVehicleId]),
  );

  function openForm(id?: number) {
    router.push(
      id
        ? { pathname: '/expense-form', params: { id: String(id) } }
        : {
            pathname: '/expense-form',
            params:
              selectedVehicleId != null
                ? { vehicleId: String(selectedVehicleId) }
                : {},
          },
    );
  }

  async function handleDelete(expense: Expense) {
    await deleteExpense(db, expense.id);
    setExpenses((prev) => prev.filter((item) => item.id !== expense.id));
  }

  return (
    <LogsScaffold
      segment="expenses"
      onSegmentChange={() => router.replace('/logs')}
      onAdd={() => openForm()}
      vehicles={vehicles}
      selectedVehicleId={selectedVehicleId}
      onVehicleSelect={handleSelectVehicle}
    >
      {loading ? (
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      ) : (
        <FlatList
          data={expenses}
          keyExtractor={(item) => String(item.id)}
          contentContainerStyle={{ padding: 16, paddingBottom: 120, gap: 12 }}
          ListEmptyComponent={
            <View className="items-center gap-2 px-8 py-24">
              <Text className="font-sans-semibold text-lg text-foreground">
                {t('maintenance.emptyExpensesTitle')}
              </Text>
              <Text className="text-center font-sans text-sm text-foreground-muted">
                {vehicles.length > 0
                  ? t('maintenance.emptyExpensesHint')
                  : t('maintenance.addVehicleFirst')}
              </Text>
            </View>
          }
          renderItem={({ item }) => (
            <SwipeableRow onDelete={() => handleDelete(item)}>
              <ExpenseCard expense={item} onPress={() => openForm(item.id)} />
            </SwipeableRow>
          )}
        />
      )}
    </LogsScaffold>
  );
}
