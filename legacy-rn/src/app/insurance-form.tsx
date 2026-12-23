import { useInactiveVehicleGuard } from '@/hooks/useInactiveVehicleGuard';
/**
 * Insurance & policy tracking — create / edit.
 *
 * One screen for both modes, keyed off the `id` route param exactly like
 * `maintenance-form`: `id` present => edit, absent => create.
 *
 * The end date is deliberately OPTIONAL. An open-ended policy is legal, so the
 * field starts empty, says so, and can be cleared again — `null` `endDate` is
 * the normal "no expiry recorded" value, not missing data.
 *
 * The status selector writes the STORED status. `effectiveStatus` in the data
 * layer is what the list reads, so selecting "active" on a policy whose end
 * date has already passed still shows as expired: this screen never tries to
 * out-guess that derivation.
 */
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
  View,
} from 'react-native';

import {
  AttachmentField,
  parseAttachments,
} from '@/components/attachment-field';
import { DateField } from '@/components/date-field';
import { FormField } from '@/components/form-field';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import { useAppTheme } from '@/context/settings';
import {
  POLICY_TYPES,
  createInsurancePolicy,
  getInsurancePolicyById,
  updateInsurancePolicy,
  type InsurancePolicyInput,
  type PolicyStatus,
} from '@/db/insurance';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import { getPrimaryVehicle, getVehicles, type Vehicle } from '@/db/vehicles';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { isValidISODate } from '@/utils/date';
import { toISODateLocal } from '@/utils/record-filter';

/** Every stored status, in lifecycle order. */
const POLICY_STATUSES: readonly PolicyStatus[] = [
  'active',
  'pending',
  'expired',
  'cancelled',
];

type FieldErrors = {
  provider?: string;
  startDate?: string;
  endDate?: string;
  premium?: string;
  deductible?: string;
  coverageAmount?: string;
};

/**
 * Money field parser. `undefined` means "typed something that is not a
 * non-negative number", `null` means "left empty" — the two are different
 * validation outcomes, so they are different return values.
 */
function parseAmount(raw: string): number | null | undefined {
  const text = raw.trim();
  if (text === '') {
    return null;
  }
  const value = Number(text);
  if (!Number.isFinite(value) || value < 0) {
    return undefined;
  }
  return value;
}

export default function InsuranceFormScreen() {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{ id?: string; vehicleId?: string }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const { ensureVehicleActive, inactiveVehicleDialog } =
    useInactiveVehicleGuard(vehicleId, !editingId);
  const [provider, setProvider] = useState('');
  const [policyNumber, setPolicyNumber] = useState('');
  const [policyType, setPolicyType] = useState<string>(POLICY_TYPES[0]);
  const [premium, setPremium] = useState('');
  const [deductible, setDeductible] = useState('');
  const [coverageAmount, setCoverageAmount] = useState('');
  const [startDate, setStartDate] = useState(() => toISODateLocal(new Date()));
  const [endDate, setEndDate] = useState('');
  const [status, setStatus] = useState<PolicyStatus>('active');
  const [notes, setNotes] = useState('');
  const [attachments, setAttachments] = useState<string[]>([]);
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);
  const [attachmentBusy, setAttachmentBusy] = useState(false);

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
          (await getPrimaryVehicle(db));
      }
      if (!active) return;
      // The RECORD wins over the remembered vehicle: editing must not silently
      // move a policy onto whichever car was looked at last.
      if (editingId) {
        const policy = await getInsurancePolicyById(db, editingId);
        if (!active || !policy) return;
        setVehicleId(policy.vehicleId);
        setProvider(policy.provider);
        setPolicyNumber(policy.policyNumber ?? '');
        setPolicyType(policy.policyType);
        setPremium(policy.premium > 0 ? String(policy.premium) : '');
        setDeductible(
          policy.deductible != null ? String(policy.deductible) : '',
        );
        setCoverageAmount(
          policy.coverageAmount != null ? String(policy.coverageAmount) : '',
        );
        setStartDate(policy.startDate);
        setEndDate(policy.endDate ?? '');
        setStatus(policy.status);
        setNotes(policy.notes ?? '');
        setAttachments(parseAttachments(policy.attachments));
        return;
      }
      if (vehicle) {
        setVehicleId(vehicle.id);
      }
    }
    load();

    return () => {
      active = false;
    };
  }, [db, editingId, params.vehicleId]);

  async function handleSave() {
    if (saving || attachmentBusy) return;
    if (vehicleId == null) {
      Alert.alert(
        t('maintenance.noVehicle'),
        t('maintenance.createVehicleFirst'),
      );
      return;
    }
    if (!(await ensureVehicleActive())) return;

    const providerText = provider.trim();
    const startText = startDate.trim();
    const endText = endDate.trim();

    const next: FieldErrors = {};
    if (providerText === '') {
      next.provider = t('common.validation.required');
    }
    if (startText === '') {
      next.startDate = t('common.validation.required');
    } else if (!isValidISODate(startText)) {
      next.startDate = t('common.validation.invalidDate');
    }
    if (endText !== '') {
      if (!isValidISODate(endText)) {
        next.endDate = t('common.validation.invalidDate');
      } else if (isValidISODate(startText) && endText < startText) {
        // ISO dates compare correctly as strings, which is why the schema
        // stores them as `YYYY-MM-DD` rather than as a timestamp.
        next.endDate = t('common.validation.endBeforeStart');
      }
    }
    const premiumValue = parseAmount(premium);
    const deductibleValue = parseAmount(deductible);
    const coverageValue = parseAmount(coverageAmount);
    if (premiumValue === undefined) {
      next.premium = t('common.validation.invalidNumber');
    }
    if (deductibleValue === undefined) {
      next.deductible = t('common.validation.invalidNumber');
    }
    if (coverageValue === undefined) {
      next.coverageAmount = t('common.validation.invalidNumber');
    }

    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    setSaving(true);
    try {
      const input: InsurancePolicyInput = {
        vehicleId,
        provider: providerText,
        policyNumber: policyNumber.trim() === '' ? null : policyNumber.trim(),
        policyType,
        premium: premiumValue ?? 0,
        deductible: deductibleValue ?? null,
        coverageAmount: coverageValue ?? null,
        startDate: startText,
        endDate: endText === '' ? null : endText,
        status,
        notes: notes.trim() === '' ? null : notes.trim(),
        attachments:
          attachments.length > 0 ? JSON.stringify(attachments) : null,
      };
      if (editingId) {
        await updateInsurancePolicy(db, editingId, input);
      } else {
        await createInsurancePolicy(db, input);
      }
      // Same helper every other form uses to remember the scoped vehicle.
      await setLastVehicleId(db, vehicleId);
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
      {inactiveVehicleDialog}
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-xl text-foreground">
          {editingId ? t('insurance.form.edit') : t('insurance.form.new')}
        </Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.close')}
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
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {t('insurance.form.vehicle')}
            </Text>
            {vehicles.length > 0 && vehicleId != null ? (
              <VehicleDropdown
                vehicles={vehicles}
                selectedId={vehicleId}
                onSelect={(id, returnedVehicle) => {
                  if (returnedVehicle)
                    setVehicles((current) => [
                      ...current.filter((vehicle) => vehicle.id !== id),
                      returnedVehicle,
                    ]);
                  setVehicleId(id);
                  void setLastVehicleId(db, id);
                }}
              />
            ) : (
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('insurance.form.addVehicle')}
                onPress={() => router.push('/vehicle-form')}
                className="flex-row items-center gap-3 rounded-2xl border border-dashed border-border bg-card px-4 py-3 active:opacity-80"
              >
                <Ionicons name="add" size={20} color={palette.brand} />
                <Text className="flex-1 font-sans-medium text-base text-brand">
                  {t('insurance.form.addVehicle')}
                </Text>
              </Pressable>
            )}
          </View>
          <FormField
            label={t('insurance.form.provider')}
            value={provider}
            onChangeText={setProvider}
            placeholder={t('insurance.form.providerPlaceholder')}
            autoCapitalize="words"
            error={errors.provider}
          />
          <FormField
            label={t('insurance.form.policyNumber')}
            value={policyNumber}
            onChangeText={setPolicyNumber}
            placeholder={t('insurance.form.policyNumberPlaceholder')}
            autoCapitalize="characters"
            mono
          />
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {t('insurance.form.policyType')}
            </Text>
            <View className="flex-row flex-wrap gap-2">
              {POLICY_TYPES.map((option) => {
                const active = option === policyType;
                return (
                  <Pressable
                    key={option}
                    accessibilityRole="radio"
                    accessibilityState={{ selected: active }}
                    onPress={() => setPolicyType(option)}
                    className={`rounded-full border px-3 py-1.5 ${active ? 'border-brand bg-brand' : 'border-border bg-card'}`}
                  >
                    <Text
                      className={`text-sm ${active ? 'font-sans-semibold text-on-brand' : 'font-sans text-foreground'}`}
                    >
                      {t(`insurance.type.${option}`, { defaultValue: option })}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </View>
          <FormField
            label={t('insurance.form.premium')}
            value={premium}
            onChangeText={setPremium}
            placeholder={t('insurance.form.premiumPlaceholder')}
            keyboardType="decimal-pad"
            error={errors.premium}
            mono
          />
          <View className="flex-row gap-3">
            <View className="flex-1">
              <FormField
                label={t('insurance.form.deductible')}
                value={deductible}
                onChangeText={setDeductible}
                placeholder="0"
                keyboardType="decimal-pad"
                error={errors.deductible}
                mono
              />
            </View>
            <View className="flex-1">
              <FormField
                label={t('insurance.form.coverageAmount')}
                value={coverageAmount}
                onChangeText={setCoverageAmount}
                placeholder="0"
                keyboardType="decimal-pad"
                error={errors.coverageAmount}
                mono
              />
            </View>
          </View>
          <DateField
            label={t('insurance.form.startDate')}
            value={startDate}
            onChange={setStartDate}
            error={errors.startDate}
          />
          <View className="gap-1">
            <DateField
              label={t('insurance.form.endDate')}
              value={endDate}
              onChange={setEndDate}
              error={errors.endDate}
              hint={
                endDate === '' ? t('insurance.form.endDateOptional') : undefined
              }
            />
            {endDate !== '' ? (
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('insurance.form.clearEndDate')}
                onPress={() => setEndDate('')}
                hitSlop={8}
                className="self-start py-1 active:opacity-70"
              >
                <Text className="font-sans-medium text-xs text-brand">
                  {t('insurance.form.clearEndDate')}
                </Text>
              </Pressable>
            ) : null}
          </View>
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {t('insurance.form.status')}
            </Text>
            <View className="flex-row flex-wrap gap-2">
              {POLICY_STATUSES.map((option) => {
                const active = option === status;
                return (
                  <Pressable
                    key={option}
                    accessibilityRole="radio"
                    accessibilityState={{ selected: active }}
                    onPress={() => setStatus(option)}
                    className={`rounded-full border px-3 py-1.5 ${active ? 'border-brand bg-brand' : 'border-border bg-card'}`}
                  >
                    <Text
                      className={`text-sm ${active ? 'font-sans-semibold text-on-brand' : 'font-sans text-foreground'}`}
                    >
                      {t(`insurance.status.${option}`, {
                        defaultValue: option,
                      })}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </View>
          <FormField
            label={t('insurance.form.notes')}
            value={notes}
            onChangeText={setNotes}
            placeholder={t('insurance.form.notesPlaceholder')}
            autoCapitalize="sentences"
            multiline
            numberOfLines={3}
            textAlignVertical="top"
          />
          <AttachmentField
            value={attachments}
            onChange={setAttachments}
            onBusyChange={setAttachmentBusy}
          />
          <Pressable
            accessibilityRole="button"
            onPress={() => void handleSave()}
            disabled={saving || attachmentBusy}
            className="items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {saving
                ? t('insurance.form.saving')
                : editingId
                  ? t('insurance.form.saveChanges')
                  : t('insurance.form.addPolicy')}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
