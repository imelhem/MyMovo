import { LogNotFoundError } from '@/db/logTransaction';
import {
  useLogSubmission,
  LogPermissionDenied,
} from '@/hooks/useLogSubmission';
import { useInactiveVehicleGuard } from '@/hooks/useInactiveVehicleGuard';
import { useLogValidation } from '@/hooks/useLogValidation';
import { createLogAndCompleteReminder } from '@/db/reminderLogging';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useRef, useState } from 'react';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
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

import {
  AttachmentField,
  parseAttachments,
} from '@/components/attachment-field';
import { DateField } from '@/components/date-field';
import { FormField } from '@/components/form-field';
import { ListSelectField } from '@/components/list-select-field';
import { MultiTypeModal } from '@/components/multi-type-modal';
import { TimeField } from '@/components/time-field';
import { useAppTheme } from '@/context/settings';
import { createExpense, getExpenseById, updateExpense } from '@/db/expenses';
import { addListItem, getListItems, type ListItem } from '@/db/lists';
import { getReminderById } from '@/db/reminders';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import type { OdometerUnit } from '@/db/settings';
import {
  getLatestOdometerReading,
  getPrimaryVehicle,
  getVehicles,
  type Vehicle,
} from '@/db/vehicles';
import { isValidISODate, isValidTime, nowTime, todayISO } from '@/utils/date';
import { formatKm, formatMoney } from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type FieldErrors = {
  save?: string;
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
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const { validateLog, validationDialog } = useLogValidation();
  const router = useRouter();
  const params = useLocalSearchParams<{
    id?: string;
    vehicleId?: string;
    reminderId?: string;
  }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const { ensureVehicleActive, inactiveVehicleDialog } =
    useInactiveVehicleGuard(vehicleId, !editingId);
  const [odometerUnit, setOdometerUnit] = useState<OdometerUnit | undefined>(
    undefined,
  );
  const [lastReading, setLastReading] = useState<number | null>(null);
  const [title, setTitle] = useState('');
  const [date, setDate] = useState(todayISO());
  const [time, setTime] = useState(nowTime());
  const [odometer, setOdometer] = useState('');
  const [selected, setSelected] = useState<string[]>([]);
  const [extraTypes, setExtraTypes] = useState<string[]>([]);
  const [typesOpen, setTypesOpen] = useState(false);
  const [description, setDescription] = useState('');
  const [costs, setCosts] = useState<Record<string, string>>({});
  const [discount, setDiscount] = useState('');
  const [locationId, setLocationId] = useState<number | null>(null);
  const [driverId, setDriverId] = useState<number | null>(null);
  const [paymentMethod, setPaymentMethod] = useState('');
  const [paymentItems, setPaymentItems] = useState<ListItem[]>([]);
  const [notes, setNotes] = useState('');
  const [attachments, setAttachments] = useState<string[]>([]);
  const [reminderId, setReminderId] = useState<number | null>(null);
  const [reminderCompletionCount, setReminderCompletionCount] = useState<
    number | null
  >(null);
  const [errors, setErrors] = useState<FieldErrors>({});
  const { saving, allowed, begin, end, commit, isCurrent } = useLogSubmission(
    editingId != null,
  );
  const [attachmentBusy, setAttachmentBusy] = useState(false);
  const vehicleRequest = useRef(0);
  const [vehicleLoading, setVehicleLoading] = useState(false);
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);

  async function applyVehicle(vehicle: Vehicle | null) {
    if (!vehicle) {
      return;
    }
    setVehicleId(vehicle.id);
    setOdometerUnit(vehicle.odometerUnit);
    const request = ++vehicleRequest.current;
    setVehicleLoading(true);
    try {
      const reading = await getLatestOdometerReading(
        db,
        vehicle.id,
        editingId != null ? { table: 'expenses', id: editingId } : undefined,
      );
      if (request !== vehicleRequest.current) return;
      setLastReading(reading);
      if (!editingId) {
        setOdometer(reading != null ? String(reading + 1) : '');
      }
    } finally {
      if (request === vehicleRequest.current) setVehicleLoading(false);
    }
  }

  useEffect(() => {
    let active = true;
    async function load() {
      const list = await getVehicles(db);
      if (!active) return;
      setVehicles(list);
      let vehicle =
        params.vehicleId != null
          ? (list.find((v) => v.id === Number(params.vehicleId)) ?? null)
          : null;
      if (!vehicle) {
        const lastId = await getLastVehicleId(db);
        vehicle =
          (lastId != null ? list.find((v) => v.id === lastId) : null) ??
          list[0] ??
          null;
      }
      if (!vehicle) {
        vehicle = await getPrimaryVehicle(db);
        if (!active) return;
      }
      if (!active) return;
      await applyVehicle(vehicle);
      if (vehicle) {
        void setLastVehicleId(db, vehicle.id);
      }

      const methods = await getListItems(db, 'payment_method');
      if (!active) return;
      setPaymentItems(methods);

      if (editingId) {
        const expense = await getExpenseById(db, editingId);
        if (!active || !expense) return;
        const recordVehicle =
          list.find((v) => v.id === expense.vehicleId) ?? null;
        if (recordVehicle) {
          await applyVehicle(recordVehicle);
        }
        setTitle(expense.title ?? '');
        setDate(expense.date);
        setTime(expense.time ?? '');
        setSelected(expense.categories);
        setDescription(expense.description ?? '');
        const nextCosts: Record<string, string> = {};
        for (const item of expense.items) {
          nextCosts[item.category.toLowerCase()] = String(item.amount);
        }
        setCosts(nextCosts);
        setDiscount(expense.discount > 0 ? String(expense.discount) : '');
        setOdometer(expense.odometer != null ? String(expense.odometer) : '');
        setLocationId(expense.locationId);
        setDriverId(expense.driverId);
        setPaymentMethod(expense.paymentMethod ?? '');
        setNotes(expense.notes ?? '');
        setAttachments(parseAttachments(expense.attachments));
      }

      if (!editingId && params.reminderId) {
        const reminder = await getReminderById(db, Number(params.reminderId));
        if (!active || !reminder) return;
        const reminderVehicle = list.find(
          (entry) => entry.id === reminder.vehicleId,
        );
        if (!reminderVehicle) return;
        await applyVehicle(reminderVehicle);
        if (!active) return;
        setReminderId(reminder.id);
        setReminderCompletionCount(
          reminder.completedCount + (reminder.status === 'done' ? 0 : 1),
        );
        setAttachments(parseAttachments(reminder.attachments));
        if (reminder.title) {
          setTitle(reminder.title);
        }
        if (reminder.category) {
          setSelected([reminder.category]);
        }
        if (reminder.dueOdometer != null) {
          setOdometer((current) =>
            String(Math.max(Number(current) || 0, reminder.dueOdometer ?? 0)),
          );
        }
        if (reminder.description) {
          setNotes(reminder.description);
        }
      }
    }
    load();

    return () => {
      active = false;
      vehicleRequest.current += 1;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [db, editingId, params.vehicleId, params.reminderId]);

  function costOf(name: string): number {
    const parsed = parseFloat(costs[name.toLowerCase()] ?? '0');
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

  function handleAddedType(name: string) {
    setExtraTypes((prev) =>
      prev.some((c) => c.toLowerCase() === name.toLowerCase())
        ? prev
        : [...prev, name],
    );
    setSelected((prev) =>
      prev.some((c) => c.toLowerCase() === name.toLowerCase())
        ? prev
        : [...prev, name],
    );
  }

  async function handleSave() {
    if (vehicleLoading || attachmentBusy || !begin()) return;
    try {
      if (vehicleId == null) {
        Alert.alert(
          t('maintenance.noVehicle'),
          t('maintenance.createVehicleFirst'),
        );
        return;
      }
      if (!(await ensureVehicleActive())) return;

      const next: FieldErrors = {};
      if (!isValidISODate(date)) {
        next.date = t('common.validation.invalidDate');
      }
      if (time.trim() !== '' && !isValidTime(time)) {
        next.time = t('common.validation.invalidTime');
      }
      if (selected.length === 0) {
        next.categories = t('maintenance.expenseForm.selectType');
      }
      let costsValid = true;
      for (const name of selected) {
        const text = (costs[name.toLowerCase()] ?? '0').trim();
        if (
          text === '' ||
          !(Number.isFinite(Number(text)) && Number(text) >= 0)
        ) {
          costsValid = false;
          break;
        }
      }
      if (!costsValid) {
        next.costs = t('common.validation.itemPriceRequired');
      }
      if (
        discountText !== '' &&
        !(Number.isFinite(discountParsed) && discountParsed >= 0)
      ) {
        next.discount = t('common.validation.invalidDiscount');
      } else if (discountClean > itemsTotal) {
        next.discount = t('common.validation.discountTooHigh');
      }

      const odometerText = odometer.trim();
      const odometerValue = odometerText === '' ? null : Number(odometerText);
      if (
        odometerValue != null &&
        (Number.isNaN(odometerValue) || odometerValue < 0)
      ) {
        next.odometer = t('common.validation.invalidOdometer');
      }

      setErrors(next);
      if (Object.keys(next).length > 0) {
        return;
      }

      if (
        !(await validateLog({
          kind: 'expense',
          vehicleId,
          id: editingId,
          date,
          time,
          category: [...selected]
            .map((v) => v.trim().toLowerCase())
            .sort()
            .join('|'),
          amount: total,
          odometer: odometerValue,
        }))
      )
        return;

      await commit(db, async (tx) => {
        for (const name of selected) {
          await addListItem(tx, 'expense_category', name);
        }
        const cleanMethod = paymentMethod.trim();
        if (cleanMethod) {
          await addListItem(tx, 'payment_method', cleanMethod);
        }
        const cleanTitle = title.trim();
        const input = {
          vehicleId,
          date: date.trim(),
          time: time.trim() === '' ? null : time.trim(),
          title: cleanTitle === '' ? null : cleanTitle,
          category: selected[0],
          categories: selected,
          items: selected.map((name) => ({
            category: name,
            amount: costOf(name),
          })),
          description: description.trim() === '' ? null : description.trim(),
          amount: total,
          discount: discountClean,
          odometer: odometerValue,
          locationId,
          driverId,
          paymentMethod: cleanMethod === '' ? null : cleanMethod,
          notes: notes.trim() === '' ? null : notes.trim(),
          attachments:
            attachments.length > 0 ? JSON.stringify(attachments) : null,
        };
        if (editingId) {
          await updateExpense(tx, editingId, input);
        } else {
          await createLogAndCompleteReminder(
            tx,
            {
              reminderId,
              vehicleId,
              odometer: odometerValue,
              date: input.date,
              allowCompleted: true,
              completionCount: reminderCompletionCount,
            },
            (tx) => createExpense(tx, input),
          );
        }
      });
      if (isCurrent()) router.back();
    } catch (error) {
      console.error('Expense log save failed:', error);
      setErrors((current) => ({
        ...current,
        save:
          error instanceof LogNotFoundError
            ? t('maintenance.logMissing')
            : reminderId != null
              ? t('maintenance.reminderLogSaveFailed')
              : t('maintenance.logSaveFailed'),
      }));
    } finally {
      end();
    }
  }

  const paymentValueId =
    paymentItems.find(
      (i) => i.name.toLowerCase() === paymentMethod.trim().toLowerCase(),
    )?.id ?? null;

  if (!allowed) return <LogPermissionDenied />;

  return (
    <KeyboardAvoidingView
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      className="flex-1 bg-background"
    >
      {inactiveVehicleDialog}
      {validationDialog}
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-xl text-foreground">
          {editingId
            ? t('maintenance.expenseForm.edit')
            : t('maintenance.expenseForm.new')}
        </Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.close')}
          disabled={saving}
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
          <VehicleDropdown
            vehicles={vehicles}
            selectedId={vehicleId}
            onSelect={(id, returnedVehicle) => {
              if (returnedVehicle)
                setVehicles((current) => [
                  ...current.filter((vehicle) => vehicle.id !== id),
                  returnedVehicle,
                ]);
              const selectedVehicle =
                returnedVehicle ?? vehicles.find((v) => v.id === id);
              if (!selectedVehicle || (id === vehicleId && !returnedVehicle))
                return;
              setErrors({});
              if (id !== vehicleId) setReminderId(null);
              void applyVehicle(selectedVehicle);
              void setLastVehicleId(db, id);
            }}
          />

          <FormField
            label={t('maintenance.expenseForm.title')}
            value={title}
            onChangeText={setTitle}
            placeholder={t('maintenance.expenseForm.titlePlaceholder')}
            autoCapitalize="sentences"
          />
          <View className="flex-row gap-3">
            <View className="flex-1">
              <DateField
                label={t('maintenance.expenseForm.date')}
                value={date}
                onChange={setDate}
                error={errors.date}
              />
            </View>
            <View className="flex-1">
              <TimeField
                label={t('maintenance.expenseForm.time')}
                value={time}
                onChange={setTime}
                error={errors.time}
              />
            </View>
          </View>
          <FormField
            label={t('maintenance.expenseForm.odometer')}
            value={odometer}
            onChangeText={setOdometer}
            placeholder={t('maintenance.expenseForm.odometerPlaceholder')}
            keyboardType="number-pad"
            error={errors.odometer}
            hint={
              lastReading != null
                ? t('maintenance.expenseForm.lastRecorded', {
                    value: formatKm(lastReading, odometerUnit),
                  })
                : undefined
            }
            mono
          />
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {selected.length > 0
                ? t('maintenance.expenseForm.expenseType', {
                    count: selected.length,
                  })
                : t('maintenance.expenseForm.expenseTypeLabel')}
            </Text>
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t(
                'maintenance.expenseForm.selectExpenseTypes',
              )}
              onPress={() => setTypesOpen(true)}
              className={`flex-row items-center gap-3 rounded-xl border bg-card py-2.5 pl-4 pr-2.5 ${
                errors.categories ? 'border-danger' : 'border-border'
              }`}
            >
              <Text
                className={`flex-1 font-sans text-base ${
                  selected.length > 0
                    ? 'text-foreground'
                    : 'text-foreground-muted'
                }`}
                numberOfLines={1}
              >
                {selected.length > 0
                  ? selected.join(t('common.listSeparator'))
                  : t('maintenance.expenseForm.selectExpenseTypes')}
              </Text>
              <View className="h-9 w-9 items-center justify-center rounded-lg bg-brand">
                <Ionicons
                  name="search-outline"
                  size={19}
                  color={palette.onBrand}
                />
              </View>
            </Pressable>
            {errors.categories ? (
              <Text className="font-sans text-xs text-danger">
                {errors.categories}
              </Text>
            ) : null}
          </View>
          {selected.length > 0 ? (
            <View className="gap-1.5">
              <Text className="font-sans-medium text-sm text-foreground">
                {t('maintenance.expenseForm.costPerType')}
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
                    value={costs[name.toLowerCase()] ?? '0'}
                    onChangeText={(text) =>
                      setCosts((prev) => ({
                        ...prev,
                        [name.toLowerCase()]: text,
                      }))
                    }
                    placeholder="0.00"
                    placeholderTextColor={palette.foregroundMuted}
                    keyboardType="decimal-pad"
                    className="w-28 rounded-2xl border border-border bg-card px-4 py-3 font-mono text-base text-foreground"
                  />
                  <Pressable
                    accessibilityRole="button"
                    accessibilityLabel={t(
                      'maintenance.expenseForm.removeType',
                      { name },
                    )}
                    onPress={() => toggleCategory(name)}
                    className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
                  >
                    <Ionicons
                      name="close"
                      size={18}
                      color={palette.foregroundMuted}
                    />
                  </Pressable>
                </View>
              ))}
              {errors.costs ? (
                <Text className="font-sans text-xs text-danger">
                  {errors.costs}
                </Text>
              ) : null}
            </View>
          ) : null}
          <FormField
            label={t('maintenance.expenseForm.discount')}
            value={discount}
            onChangeText={setDiscount}
            placeholder={t('maintenance.expenseForm.discountPlaceholder')}
            keyboardType="decimal-pad"
            error={errors.discount}
            mono
          />
          <View className="flex-row items-center justify-between rounded-2xl border border-brand/40 bg-brand/10 p-4">
            <Text className="font-sans-medium text-sm text-foreground-muted">
              {t('maintenance.expenseForm.total')}
            </Text>
            <Text className="font-mono-bold text-2xl text-brand">
              {formatMoney(total)}
            </Text>
          </View>
          {errors.total ? (
            <Text className="font-sans text-xs text-danger">
              {errors.total}
            </Text>
          ) : null}
          <ListSelectField
            label={t('maintenance.expenseForm.location')}
            listCategory="place"
            valueId={locationId}
            onChange={setLocationId}
            placeholder={t('maintenance.expenseForm.selectLocation')}
          />
          <ListSelectField
            label={t('maintenance.expenseForm.driver')}
            listCategory="driver"
            valueId={driverId}
            onChange={setDriverId}
            placeholder={t('maintenance.expenseForm.selectDriver')}
          />
          <ListSelectField
            label={t('maintenance.expenseForm.payment')}
            listCategory="payment_method"
            valueId={paymentValueId}
            onChange={(_id, item) => {
              setPaymentMethod(item?.name ?? '');
              if (item)
                setPaymentItems((current) =>
                  current.some((entry) => entry.id === item.id)
                    ? current
                    : [...current, item],
                );
            }}
            placeholder={t('maintenance.expenseForm.selectPayment')}
          />
          <FormField
            label={t('maintenance.expenseForm.notes')}
            value={notes}
            onChangeText={setNotes}
            placeholder={t('maintenance.expenseForm.notesPlaceholder')}
            autoCapitalize="sentences"
            multiline
            numberOfLines={3}
            textAlignVertical="top"
          />
          {errors.save ? (
            <Text
              accessibilityRole="alert"
              className="font-sans text-sm text-danger"
            >
              {errors.save}
            </Text>
          ) : null}
          <AttachmentField
            value={attachments}
            onChange={setAttachments}
            onBusyChange={setAttachmentBusy}
          />
          <Pressable
            accessibilityRole="button"
            onPress={handleSave}
            disabled={saving || vehicleLoading || attachmentBusy}
            className="items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {saving
                ? t('maintenance.expenseForm.saving')
                : editingId
                  ? t('maintenance.expenseForm.saveChanges')
                  : t('maintenance.expenseForm.addExpense')}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
      <MultiTypeModal
        visible={typesOpen}
        onClose={() => setTypesOpen(false)}
        title={t('maintenance.expenseForm.typesTitle')}
        listCategory="expense_category"
        selected={selected}
        onToggle={toggleCategory}
        onAdded={handleAddedType}
        extraNames={['Other', ...extraTypes]}
      />
    </KeyboardAvoidingView>
  );
}
