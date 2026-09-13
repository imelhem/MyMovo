import Ionicons from '@expo/vector-icons/Ionicons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useState } from 'react';
import {
  Alert,
  KeyboardAvoidingView,
  Platform,
  Pressable,
  ScrollView,
  Text,
  TextInput,
  View,
} from 'react-native';

import { FormField } from '@/components/form-field';
import { DateField } from '@/components/date-field';
import { useAppTheme } from '@/context/settings';
import { createExpense, getExpenseById, updateExpense } from '@/db/expenses';
import { getVehicleById, getPrimaryVehicle } from '@/db/vehicles';
import { isValidISODate, todayISO } from '@/utils/date';

const CATEGORIES = [
  'Fuel',
  'Maintenance',
  'Tolls',
  'Parking',
  'Insurance',
  'Cleaning',
  'Other',
];

type FieldErrors = {
  date?: string;
  category?: string;
  amount?: string;
};

export default function ExpenseFormScreen() {
  const { palette } = useAppTheme();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{ id?: string; vehicleId?: string }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const [date, setDate] = useState(todayISO());
  const [category, setCategory] = useState('');
  const [description, setDescription] = useState('');
  const [amount, setAmount] = useState('');
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    let active = true;
    async function load() {
      const vehicle =
        params.vehicleId != null
          ? await getVehicleById(db, Number(params.vehicleId))
          : await getPrimaryVehicle(db);
      if (!active) return;
      setVehicleId(vehicle?.id ?? null);

      if (editingId) {
        const expense = await getExpenseById(db, editingId);
        if (!active || !expense) return;
        setDate(expense.date);
        setCategory(expense.category);
        setDescription(expense.description ?? '');
        setAmount(String(expense.amount));
      }
    }
    load();
    return () => {
      active = false;
    };
  }, [db, editingId, params.vehicleId]);

  const amountValue = parseFloat(amount);

  async function handleSave() {
    if (vehicleId == null) {
      Alert.alert('No vehicle', 'Create a vehicle in the Garage first.');
      return;
    }

    const next: FieldErrors = {};
    if (!isValidISODate(date)) {
      next.date = 'Use the format YYYY-MM-DD.';
    }
    if (category.trim() === '') {
      next.category = 'Category is required.';
    }
    if (Number.isNaN(amountValue) || amountValue <= 0) {
      next.amount = 'Enter an amount greater than 0.';
    }

    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    setSaving(true);
    try {
      const input = {
        vehicleId,
        date: date.trim(),
        category: category.trim(),
        description: description.trim() === '' ? null : description.trim(),
        amount: amountValue,
        odometer: null,
        notes: null,
      };
      if (editingId) {
        await updateExpense(db, editingId, input);
      } else {
        await createExpense(db, input);
      }
      router.back();
    } finally {
      setSaving(false);
    }
  }

  return (
    <KeyboardAvoidingView
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      className="flex-1 bg-background"
    >
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-xl text-foreground">
          {editingId ? 'Edit Expense' : 'New Expense'}
        </Text>
        <Pressable
          accessibilityRole="button"
          onPress={() => router.back()}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
        >
          <Ionicons name="close" size={22} color={palette.foreground} />
        </Pressable>
      </View>
      <ScrollView
        keyboardShouldPersistTaps="handled"
        contentContainerStyle={{ paddingBottom: 32 }}
      >
        <View className="gap-4 p-4">
          <DateField
            label="Date"
            value={date}
            onChange={setDate}
            error={errors.date}
          />
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              Category
            </Text>
            <View className="flex-row flex-wrap gap-2">
              {CATEGORIES.map((option) => {
                const active = option === category;
                return (
                  <Pressable
                    key={option}
                    accessibilityRole="radio"
                    accessibilityState={{ selected: active }}
                    onPress={() => setCategory(option)}
                    className={`rounded-full border px-3 py-1.5 ${
                      active
                        ? 'border-brand bg-brand'
                        : 'border-border bg-card'
                    }`}
                  >
                    <Text
                      className={`text-sm ${
                        active
                          ? 'font-sans-semibold text-on-brand'
                          : 'font-sans text-foreground'
                      }`}
                    >
                      {option}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
            <TextInput
              value={category}
              onChangeText={setCategory}
              placeholder="Or type a custom category"
              placeholderTextColor={palette.foregroundMuted}
              autoCapitalize="words"
              className={`rounded-2xl border bg-card px-4 py-3 font-sans text-base text-foreground ${
                errors.category ? 'border-danger' : 'border-border'
              }`}
            />
            {errors.category ? (
              <Text className="font-sans text-xs text-danger">{errors.category}</Text>
            ) : null}
          </View>
          <FormField
            label="Description"
            value={description}
            onChangeText={setDescription}
            placeholder="e.g. Oil change"
            autoCapitalize="sentences"
          />
          <FormField
            label="Amount"
            value={amount}
            onChangeText={setAmount}
            placeholder="e.g. 25.50"
            keyboardType="decimal-pad"
            error={errors.amount}
            mono
          />
          <Pressable
            accessibilityRole="button"
            onPress={handleSave}
            disabled={saving}
            className="items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {saving ? 'Saving…' : editingId ? 'Save changes' : 'Add expense'}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
