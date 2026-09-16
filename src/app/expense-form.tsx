import Ionicons from '@expo/vector-icons/Ionicons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useState } from 'react';
import {
  Alert,
  KeyboardAvoidingView,
  Modal,
  Platform,
  Pressable,
  ScrollView,
  Text,
  TextInput,
  View,
} from 'react-native';

import { FormField } from '@/components/form-field';
import { DateField } from '@/components/date-field';
import { TimeField } from '@/components/time-field';
import { useAppTheme } from '@/context/settings';
import { createExpense, getExpenseById, updateExpense } from '@/db/expenses';
import { addListItem, getListItems } from '@/db/lists';
import {
  getVehicleById,
  getPrimaryVehicle,
  getLatestOdometerReading,
} from '@/db/vehicles';
import { getLastVehicleId } from '@/db/settings';
import type { OdometerUnit } from '@/db/settings';
import { formatKm } from '@/utils/format';
import { isValidISODate, isValidTime, nowTime, todayISO } from '@/utils/date';
import { formatMoney } from '@/utils/format';

type FieldErrors = {
  date?: string;
  time?: string;
  categories?: string;
  costs?: string;
  discount?: string;
  total?: string;
  odometer?: string;
};

export default function ExpenseFormScreen() {
  const { palette } = useAppTheme();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{ id?: string; vehicleId?: string }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const [odometerUnit, setOdometerUnit] = useState<OdometerUnit | undefined>(
    undefined,
  );
  const [lastReading, setLastReading] = useState<number | null>(null);
  const [title, setTitle] = useState('');
  const [date, setDate] = useState(todayISO());
  const [time, setTime] = useState(nowTime());
  const [selected, setSelected] = useState<string[]>([]);
  const [categories, setCategories] = useState<string[]>(['Other']);
  const [newCategory, setNewCategory] = useState('');
  const [typesOpen, setTypesOpen] = useState(false);
  const [description, setDescription] = useState('');
  const [costs, setCosts] = useState<Record<string, string>>({});
  const [discount, setDiscount] = useState('');
  const [odometer, setOdometer] = useState('');
  const [paymentMethod, setPaymentMethod] = useState('');
  const [paymentMethods, setPaymentMethods] = useState<string[]>([]);
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    let active = true;
    async function load() {
      let vehicle =
        params.vehicleId != null
          ? await getVehicleById(db, Number(params.vehicleId))
          : null;
      if (!vehicle) {
        const lastId = await getLastVehicleId(db);
        vehicle = lastId != null ? await getVehicleById(db, lastId) : null;
      }
      if (!vehicle) {
        vehicle = await getPrimaryVehicle(db);
      }
      if (!active) return;
      setVehicleId(vehicle?.id ?? null);
      setOdometerUnit(vehicle?.odometerUnit);
      setLastReading(
        vehicle
          ? await getLatestOdometerReading(
              db,
              vehicle.id,
              editingId != null ? { table: 'expenses', id: editingId } : undefined,
            )
          : null,
      );

      const [cats, methods] = await Promise.all([
        getListItems(db, 'expense_category'),
        getListItems(db, 'payment_method'),
      ]);
      if (!active) return;
      const names = [...cats.map((c) => c.name), 'Other'].filter(
        (name, index, all) => all.indexOf(name) === index,
      );
      setCategories(names);
      setPaymentMethods(methods.map((m) => m.name));

      if (editingId) {
        const expense = await getExpenseById(db, editingId);
        if (!active || !expense) return;
        setTitle(expense.title ?? '');
        setDate(expense.date);
        setTime(expense.time ?? nowTime());
        const unknown = expense.categories.filter((c) => !names.includes(c));
        if (unknown.length > 0) {
          setCategories([...names, ...unknown]);
        }
        setSelected(expense.categories);
        setDescription(expense.description ?? '');
        const nextCosts: Record<string, string> = {};
        for (const item of expense.items) {
          nextCosts[item.category.toLowerCase()] =
            item.amount > 0 ? String(item.amount) : '';
        }
        setCosts(nextCosts);
        setDiscount(expense.discount > 0 ? String(expense.discount) : '');
        setOdometer(expense.odometer != null ? String(expense.odometer) : '');
        setPaymentMethod(expense.paymentMethod ?? '');
      }
    }
    load();
    return () => {
      active = false;
    };
  }, [db, editingId, params.vehicleId]);

  function costOf(name: string): number {
    const parsed = parseFloat(costs[name.toLowerCase()] ?? '');
    return Number.isFinite(parsed) && parsed > 0 ? parsed : 0;
  }

  const discountText = discount.trim();
  const discountParsed = discountText === '' ? 0 : Number(discountText);
  const discountClean =
    Number.isFinite(discountParsed) && discountParsed > 0 ? discountParsed : 0;
  const itemsTotal = selected.reduce((sum, name) => sum + costOf(name), 0);
  const total = Math.max(0, itemsTotal - discountClean);

  function toggleCategory(name: string) {
    setSelected((prev) =>
      prev.some((c) => c.toLowerCase() === name.toLowerCase())
        ? prev.filter((c) => c.toLowerCase() !== name.toLowerCase())
        : [...prev, name],
    );
  }

  async function handleAddCategory() {
    const clean = newCategory.trim().replace(/\s+/g, ' ');
    if (clean === '') {
      return;
    }
    const existing = categories.find(
      (c) => c.toLowerCase() === clean.toLowerCase(),
    );
    const name = existing ?? (await addListItem(db, 'expense_category', clean))?.name ?? clean;
    if (!existing) {
      setCategories((prev) => [...prev, name].sort((a, b) => a.localeCompare(b)));
    }
    setSelected((prev) =>
      prev.some((c) => c.toLowerCase() === name.toLowerCase()) ? prev : [...prev, name],
    );
    setNewCategory('');
  }

  async function handleSave() {
    if (vehicleId == null) {
      Alert.alert('No vehicle', 'Create a vehicle in the Garage first.');
      return;
    }

    const next: FieldErrors = {};
    if (!isValidISODate(date)) {
      next.date = 'Use the format YYYY-MM-DD.';
    }
    if (time.trim() !== '' && !isValidTime(time)) {
      next.time = 'Use the format HH:MM.';
    }
    if (selected.length === 0) {
      next.categories = 'Select at least one expense type.';
    }
    let costsValid = true;
    for (const name of selected) {
      const text = (costs[name.toLowerCase()] ?? '').trim();
      if (text !== '' && !(Number.isFinite(Number(text)) && Number(text) >= 0)) {
        costsValid = false;
        break;
      }
    }
    if (!costsValid) {
      next.costs = 'Costs must be valid numbers.';
    }
    if (
      discountText !== '' &&
      !(Number.isFinite(discountParsed) && discountParsed >= 0)
    ) {
      next.discount = 'Enter a valid discount.';
    } else if (discountClean > itemsTotal) {
      next.discount = 'Discount cannot exceed the total cost.';
    }
    if (total <= 0) {
      next.total = 'Enter a cost greater than 0.';
    }
    const odometerText = odometer.trim();
    const odometerValue = odometerText === '' ? null : Number(odometerText);
    if (odometerValue != null && (Number.isNaN(odometerValue) || odometerValue < 0)) {
      next.odometer = 'Enter a valid odometer reading.';
    }

    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    setSaving(true);
    try {
      for (const name of selected) {
        await addListItem(db, 'expense_category', name);
      }
      const cleanMethod = paymentMethod.trim();
      if (cleanMethod) {
        await addListItem(db, 'payment_method', cleanMethod);
      }
      const cleanTitle = title.trim();
      const input = {
        vehicleId,
        date: date.trim(),
        time: time.trim() === '' ? null : time.trim(),
        title: cleanTitle === '' ? null : cleanTitle,
        category: selected[0],
        categories: selected,
        items: selected.map((name) => ({ category: name, amount: costOf(name) })),
        description: description.trim() === '' ? null : description.trim(),
        amount: total,
        discount: discountClean,
        odometer: odometerValue,
        paymentMethod: cleanMethod === '' ? null : cleanMethod,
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
          <FormField
            label="Title"
            value={title}
            onChangeText={setTitle}
            placeholder="e.g. Monthly service visit"
            autoCapitalize="sentences"
          />
          <View className="flex-row gap-3">
            <View className="flex-1">
              <DateField
                label="Date"
                value={date}
                onChange={setDate}
                error={errors.date}
              />
            </View>
            <View className="flex-1">
              <TimeField
                label="Time"
                value={time}
                onChange={setTime}
                error={errors.time}
              />
            </View>
          </View>
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              Expense type
              {selected.length > 0 ? ` (${selected.length} selected)` : ''}
            </Text>
            <Pressable
              accessibilityRole="button"
              accessibilityLabel="Choose expense types"
              onPress={() => setTypesOpen(true)}
              className={`flex-row items-center gap-3 rounded-2xl border bg-card py-2.5 pl-4 pr-2.5 ${
                errors.categories ? 'border-danger' : 'border-border'
              }`}
            >
              <Text
                className={`flex-1 font-sans text-base ${
                  selected.length > 0 ? 'text-foreground' : 'text-foreground-muted'
                }`}
                numberOfLines={1}
              >
                {selected.length > 0 ? selected.join(', ') : 'Select expense types'}
              </Text>
              <View className="h-9 w-9 items-center justify-center rounded-full bg-brand">
                <Ionicons name="add" size={22} color={palette.onBrand} />
              </View>
            </Pressable>
            {errors.categories ? (
              <Text className="font-sans text-xs text-danger">{errors.categories}</Text>
            ) : null}
          </View>
          <FormField
            label="Description"
            value={description}
            onChangeText={setDescription}
            placeholder="e.g. Oil change"
            autoCapitalize="sentences"
          />
          {selected.length > 0 ? (
            <View className="gap-1.5">
              <Text className="font-sans-medium text-sm text-foreground">
                Cost per type
              </Text>
              {selected.map((name) => (
                <View key={name} className="flex-row items-center gap-2">
                  <Text
                    className="flex-1 font-sans text-sm text-foreground"
                    numberOfLines={1}
                  >
                    {name}
                  </Text>
                  <TextInput
                    value={costs[name.toLowerCase()] ?? ''}
                    onChangeText={(text) =>
                      setCosts((prev) => ({ ...prev, [name.toLowerCase()]: text }))
                    }
                    placeholder="0.00"
                    placeholderTextColor={palette.foregroundMuted}
                    keyboardType="decimal-pad"
                    className="w-28 rounded-2xl border border-border bg-card px-4 py-3 font-mono text-base text-foreground"
                  />
                  <Pressable
                    accessibilityRole="button"
                    accessibilityLabel={`Remove ${name}`}
                    onPress={() => toggleCategory(name)}
                    className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
                  >
                    <Ionicons name="close" size={18} color={palette.foregroundMuted} />
                  </Pressable>
                </View>
              ))}
              {errors.costs ? (
                <Text className="font-sans text-xs text-danger">{errors.costs}</Text>
              ) : null}
            </View>
          ) : null}
          <FormField
            label="Discount"
            value={discount}
            onChangeText={setDiscount}
            placeholder="e.g. 5.00"
            keyboardType="decimal-pad"
            error={errors.discount}
            mono
          />
          <View className="flex-row items-center justify-between rounded-2xl border border-brand/40 bg-brand/10 p-4">
            <Text className="font-sans-medium text-sm text-foreground-muted">
              Total
            </Text>
            <Text className="font-mono-bold text-2xl text-brand">
              {formatMoney(total)}
            </Text>
          </View>
          {errors.total ? (
            <Text className="font-sans text-xs text-danger">{errors.total}</Text>
          ) : null}
          <FormField
            label="Odometer reading"
            value={odometer}
            onChangeText={setOdometer}
            placeholder="e.g. 45000"
            keyboardType="number-pad"
            error={errors.odometer}
            hint={
              lastReading != null
                ? `Last recorded: ${formatKm(lastReading, odometerUnit)}`
                : undefined
            }
            mono
          />
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              Payment method
            </Text>
            <View className="flex-row flex-wrap gap-2">
              {paymentMethods.map((option) => {
                const active = option === paymentMethod;
                return (
                  <Pressable
                    key={option}
                    accessibilityRole="radio"
                    accessibilityState={{ selected: active }}
                    onPress={() =>
                      setPaymentMethod(active ? '' : option)
                    }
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
              value={paymentMethod}
              onChangeText={setPaymentMethod}
              placeholder="Or type a payment method"
              placeholderTextColor={palette.foregroundMuted}
              autoCapitalize="words"
              className="rounded-2xl border border-border bg-card px-4 py-3 font-sans text-base text-foreground"
            />
          </View>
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
      <Modal
        visible={typesOpen}
        transparent
        animationType="fade"
        onRequestClose={() => setTypesOpen(false)}
      >
        <View className="flex-1 items-center justify-center bg-black/60 px-6">
          <View className="max-h-[80%] w-full rounded-3xl border border-border bg-card p-4">
            <View className="flex-row items-center justify-between pb-3">
              <View>
                <Text className="font-sans-bold text-lg text-foreground">
                  Expense types
                </Text>
                <Text className="font-sans text-xs text-foreground-muted">
                  {selected.length > 0
                    ? `${selected.length} selected`
                    : 'Tap to select one or more'}
                </Text>
              </View>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Close"
                onPress={() => setTypesOpen(false)}
                className="h-9 w-9 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
              >
                <Ionicons name="close" size={20} color={palette.foreground} />
              </Pressable>
            </View>
            <View className="flex-row gap-2 pb-3">
              <TextInput
                value={newCategory}
                onChangeText={setNewCategory}
                placeholder="Add a new type…"
                placeholderTextColor={palette.foregroundMuted}
                autoCapitalize="words"
                returnKeyType="done"
                onSubmitEditing={() => void handleAddCategory()}
                className="flex-1 rounded-2xl border border-border bg-background px-4 py-3 font-sans text-base text-foreground"
              />
              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Add new expense type"
                onPress={() => void handleAddCategory()}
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
              {categories.map((option) => {
                const active = selected.some(
                  (c) => c.toLowerCase() === option.toLowerCase(),
                );
                return (
                  <Pressable
                    key={option}
                    accessibilityRole="checkbox"
                    accessibilityState={{ checked: active }}
                    onPress={() => toggleCategory(option)}
                    className="flex-row items-center gap-3 rounded-2xl px-3 py-3 active:bg-background-elevated"
                  >
                    <View
                      className={`h-6 w-6 items-center justify-center rounded-full border ${
                        active ? 'border-brand bg-brand' : 'border-border'
                      }`}
                    >
                      {active ? (
                        <Ionicons name="checkmark" size={14} color={palette.onBrand} />
                      ) : null}
                    </View>
                    <Text
                      className={`flex-1 text-base ${
                        active
                          ? 'font-sans-semibold text-foreground'
                          : 'font-sans text-foreground'
                      }`}
                    >
                      {option}
                    </Text>
                  </Pressable>
                );
              })}
            </ScrollView>
            <Pressable
              accessibilityRole="button"
              onPress={() => setTypesOpen(false)}
              className="mt-3 items-center rounded-2xl bg-brand py-3.5 active:opacity-90"
            >
              <Text className="font-sans-semibold text-base text-on-brand">
                Done{selected.length > 0 ? ` (${selected.length})` : ''}
              </Text>
            </Pressable>
          </View>
        </View>
      </Modal>
    </KeyboardAvoidingView>
  );
}
