import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import { useState, type ReactNode } from 'react';
import {
  KeyboardAvoidingView,
  Modal,
  Platform,
  Pressable,
  ScrollView,
  Text,
  TextInput,
  View,
} from 'react-native';
import { SafeAreaView, useSafeAreaInsets } from 'react-native-safe-area-context';

import {
  CURRENCIES,
  DATE_FORMATS,
  EFFICIENCY_UNITS,
  FILL_UNITS,
  currencySymbolFor,
  type AppSettings,
  type EfficiencyUnit,
  type FillUnit,
} from '@/db/settings';
import { useAppSettings } from '@/context/settings';
import { odometerUnitSuffix } from '@/utils/format';

function Section({ title, children }: { title: string; children: ReactNode }) {
  return (
    <View className="gap-1">
      <Text className="px-2 pb-1 font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
        {title}
      </Text>
      <View className="rounded-3xl border border-border bg-card px-3 py-2">
        {children}
      </View>
    </View>
  );
}

type ChipRowProps<T extends string> = {
  label: string;
  options: { key: T; label: string }[];
  value: T;
  disabled?: boolean;
  onChange: (key: T) => void;
};

function ChipRow<T extends string>({
  label,
  options,
  value,
  disabled,
  onChange,
}: ChipRowProps<T>) {
  return (
    <View className={`gap-1.5 py-2 ${disabled ? 'opacity-40' : ''}`}>
      <Text className="font-sans-medium text-sm text-foreground">{label}</Text>
      <View className="flex-row flex-wrap gap-2">
        {options.map((option) => {
          const active = option.key === value;
          return (
            <Pressable
              key={option.key}
              accessibilityRole="radio"
              accessibilityState={{ selected: active, disabled }}
              disabled={disabled}
              onPress={() => onChange(option.key)}
              className={`rounded-full border px-3 py-1.5 ${
                active
                  ? 'border-brand bg-brand'
                  : 'border-border bg-background-elevated'
              }`}
            >
              <Text
                className={`text-sm ${
                  active
                    ? 'font-sans-semibold text-on-brand'
                    : 'font-sans text-foreground'
                }`}
              >
                {option.label}
              </Text>
            </Pressable>
          );
        })}
      </View>
    </View>
  );
}

type CheckRowProps = {
  label: string;
  hint?: string;
  value: boolean;
  disabled?: boolean;
  onChange: (value: boolean) => void;
};

function CheckRow({ label, hint, value, disabled, onChange }: CheckRowProps) {
  return (
    <Pressable
      accessibilityRole="checkbox"
      accessibilityState={{ checked: value, disabled }}
      disabled={disabled}
      onPress={() => onChange(!value)}
      className={`flex-row items-center gap-3 py-2 ${disabled ? 'opacity-40' : ''}`}
    >
      <View
        className={`h-6 w-6 items-center justify-center rounded-md border-2 ${
          value ? 'border-brand bg-brand' : 'border-border bg-background-elevated'
        }`}
      >
        {value ? <Ionicons name="checkmark" size={16} color="#12161A" /> : null}
      </View>
      <View className="flex-1">
        <Text className="font-sans text-base text-foreground">{label}</Text>
        {hint ? (
          <Text className="font-sans text-sm text-foreground-muted">{hint}</Text>
        ) : null}
      </View>
    </Pressable>
  );
}

export default function SettingsScreen() {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { settings, palette, update } = useAppSettings();
  const [advanceKm, setAdvanceKm] = useState(String(settings.reminderAdvanceKm));
  const [reminderTime, setReminderTime] = useState(settings.reminderTime);
  const [currencyOpen, setCurrencyOpen] = useState(false);
  const [customOpen, setCustomOpen] = useState(false);
  const [customSymbol, setCustomSymbol] = useState(settings.customCurrencySymbol);
  const [customCode, setCustomCode] = useState(settings.customCurrencyCode);

  const currencyCodeLabel =
    settings.currency === 'custom'
      ? settings.customCurrencyCode || 'Custom'
      : settings.currency;

  function set<K extends keyof AppSettings>(key: K, value: AppSettings[K]) {
    void update({ [key]: value });
  }

  const formatLabel = (iso: string): string => {
    const parts = iso.split('T')[0].split('-');
    const map: Record<string, string> = {
      'YYYY-MM-DD': `${parts[0]}-${parts[1]}-${parts[2]}`,
      'DD-MM-YYYY': `${parts[2]}-${parts[1]}-${parts[0]}`,
      'MM-DD-YYYY': `${parts[1]}-${parts[2]}-${parts[0]}`,
    };
    return map[settings.dateFormat] ?? iso;
  };

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-2xl text-foreground">Settings</Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel="Close"
          onPress={() => {
            if (router.canGoBack()) {
              router.back();
            } else {
              router.replace('/settings');
            }
          }}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
        >
          <Ionicons name="close" size={22} color={palette.foreground} />
        </Pressable>
      </View>

      <KeyboardAvoidingView
        behavior={Platform.OS === 'ios' ? 'padding' : undefined}
        className="flex-1"
      >
        <ScrollView contentContainerClassName="gap-5 p-4 pb-16">
          <Section title="Formats">
            <ChipRow
              label="Theme"
              options={[
                { key: 'light', label: 'Light' },
                { key: 'dark', label: 'Dark' },
                { key: 'auto', label: 'Auto' },
              ]}
              value={settings.theme}
              onChange={(theme) => set('theme', theme)}
            />
            <View className="gap-1.5 py-2 opacity-40">
              <Text className="font-sans-medium text-sm text-foreground">
                Language
              </Text>
              <View className="flex-row flex-wrap gap-2">
                <Pressable
                  accessibilityRole="radio"
                  accessibilityState={{ selected: true, disabled: true }}
                  disabled
                  className="rounded-full border border-brand bg-brand px-3 py-1.5"
                >
                  <Text className="font-sans-semibold text-sm text-on-brand">
                    English
                  </Text>
                </Pressable>
              </View>
              <Text className="font-sans text-sm text-foreground-muted">
                Language selection is not available yet.
              </Text>
            </View>
            <ChipRow
              label="Date format"
              options={DATE_FORMATS.map((d) => ({ key: d, label: d }))}
              value={settings.dateFormat}
              onChange={(dateFormat) => set('dateFormat', dateFormat)}
            />
            <View className="gap-1.5 py-2">
              <Text className="font-sans-medium text-sm text-foreground">
                Currency
              </Text>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Select currency"
                onPress={() => setCurrencyOpen(true)}
                className="flex-row items-center justify-between rounded-2xl border border-border bg-background-elevated px-4 py-3 active:opacity-80"
              >
                <Text className="font-sans text-base text-foreground">
                  {currencySymbolFor(settings)}{' '}
                  <Text className="font-mono text-foreground-muted">
                    {currencyCodeLabel}
                  </Text>
                </Text>
                <Ionicons
                  name="chevron-down"
                  size={18}
                  color={palette.foregroundMuted}
                />
              </Pressable>
            </View>
            <CheckRow
              label="Show three decimal digits"
              hint="Fuel prices display with three decimals"
              value={settings.showThreeDecimals}
              onChange={(v) => set('showThreeDecimals', v)}
            />
            <CheckRow
              label="Display decimal digits"
              hint="Show cents in amounts"
              value={settings.showDecimalDigits}
              onChange={(v) => set('showDecimalDigits', v)}
            />
          </Section>

          <Section title="Units">
            <ChipRow
              label="Odometer"
              options={[
                { key: 'km', label: 'Kilometers (km)' },
                { key: 'mi', label: 'Miles (mi)' },
                { key: 'hours', label: 'Hours (hrs)' },
              ]}
              value={settings.odometerUnit}
              onChange={(odometerUnit) => set('odometerUnit', odometerUnit)}
            />
            <ChipRow<FillUnit>
              label="Fill-up units"
              options={FILL_UNITS}
              value={settings.fillUnit}
              onChange={(fillUnit) => set('fillUnit', fillUnit)}
            />
            <ChipRow<EfficiencyUnit>
              label="Fuel efficiency"
              options={EFFICIENCY_UNITS}
              value={settings.efficiencyUnit}
              onChange={(efficiencyUnit) => set('efficiencyUnit', efficiencyUnit)}
            />
          </Section>

          <Section title="Reminders">
            <View className="gap-1.5 py-2">
              <Text className="font-sans-medium text-sm text-foreground">
                Advance notice ({odometerUnitSuffix()})
              </Text>
              <TextInput
                value={advanceKm}
                onChangeText={(t) => {
                  setAdvanceKm(t);
                  const n = Number(t);
                  if (Number.isFinite(n) && n >= 0) {
                    set('reminderAdvanceKm', n);
                  }
                }}
                placeholder="e.g. 500"
                placeholderTextColor={palette.foregroundMuted}
                keyboardType="number-pad"
                className="rounded-2xl border border-border bg-background-elevated px-4 py-3 font-mono text-base text-foreground"
              />
              <Text className="font-sans text-sm text-foreground-muted">
                Show reminders {advanceKm} {odometerUnitSuffix()} before they are due.
              </Text>
            </View>
            <View className="gap-1.5 py-2">
              <Text className="font-sans-medium text-sm text-foreground">
                Best time for notifications
              </Text>
              <TextInput
                value={reminderTime}
                onChangeText={(t) => {
                  setReminderTime(t);
                  if (/^([01]?\d|2[0-3]):[0-5]\d$/.test(t.trim())) {
                    set('reminderTime', t.trim());
                  }
                }}
                placeholder="09:00"
                placeholderTextColor={palette.foregroundMuted}
                className="rounded-2xl border border-border bg-background-elevated px-4 py-3 font-mono text-base text-foreground"
              />
              <Text className="font-sans text-sm text-foreground-muted">
                Notifications are sent at this time (24-hour format).
              </Text>
            </View>
            <CheckRow
              label="Refueling notifications"
              value={settings.reminderRefueling}
              onChange={(v) => set('reminderRefueling', v)}
            />
            <CheckRow
              label="Tire pressure notifications"
              value={settings.reminderTirePressure}
              onChange={(v) => set('reminderTirePressure', v)}
            />
            <CheckRow
              label="Gas station notifications"
              value={settings.reminderGasStation}
              onChange={(v) => set('reminderGasStation', v)}
            />
          </Section>

          <Text className="text-center font-sans text-xs text-foreground-muted">
            Example: {formatLabel('2026-09-13')} · {currencySymbolFor(settings)}{' '}
            {currencyCodeLabel} · {settings.odometerUnit.toUpperCase()}
          </Text>
        </ScrollView>
      </KeyboardAvoidingView>

      <Modal
        visible={currencyOpen}
        transparent
        animationType="fade"
        onRequestClose={() => setCurrencyOpen(false)}
      >
        <View className="flex-1 justify-end bg-black/50">
          <Pressable
            accessibilityRole="button"
            accessibilityLabel="Close"
            onPress={() => setCurrencyOpen(false)}
            className="absolute inset-0"
          />
          <View
            className="rounded-t-3xl border-t border-border bg-card p-4"
            style={{ paddingBottom: Math.max(insets.bottom, 16) }}
          >
            <Text className="pb-2 font-sans-semibold text-lg text-foreground">
              Currency
            </Text>
            <ScrollView className="max-h-80">
              {CURRENCIES.map((c) => {
                const isSelected = settings.currency === c.code;
                return (
                  <Pressable
                    key={c.code}
                    accessibilityRole="radio"
                    accessibilityState={{ selected: isSelected }}
                    onPress={() => {
                      set('currency', c.code);
                      setCurrencyOpen(false);
                    }}
                    className="flex-row items-center gap-3 rounded-2xl px-2 py-3 active:opacity-70"
                  >
                    <View
                      className={`h-9 w-9 items-center justify-center rounded-full ${
                        isSelected ? 'bg-amber/20' : 'bg-background-elevated'
                      }`}
                    >
                      <Ionicons
                        name={isSelected ? 'checkmark' : 'cash-outline'}
                        size={18}
                        color={
                          isSelected ? palette.brand : palette.foregroundMuted
                        }
                      />
                    </View>
                    <Text className="w-10 font-sans text-base text-foreground">
                      {c.symbol}
                    </Text>
                    <Text className="font-mono text-sm text-foreground-muted">
                      {c.code}
                    </Text>
                  </Pressable>
                );
              })}
              {settings.customCurrencySymbol ? (
                <Pressable
                  accessibilityRole="radio"
                  accessibilityState={{ selected: settings.currency === 'custom' }}
                  onPress={() => {
                    set('currency', 'custom');
                    setCurrencyOpen(false);
                  }}
                  className="flex-row items-center gap-3 rounded-2xl px-2 py-3 active:opacity-70"
                >
                  <View
                    className={`h-9 w-9 items-center justify-center rounded-full ${
                      settings.currency === 'custom'
                        ? 'bg-amber/20'
                        : 'bg-background-elevated'
                    }`}
                  >
                    <Ionicons
                      name={
                        settings.currency === 'custom'
                          ? 'checkmark'
                          : 'cash-outline'
                      }
                      size={18}
                      color={
                        settings.currency === 'custom'
                          ? palette.brand
                          : palette.foregroundMuted
                      }
                    />
                  </View>
                  <Text className="w-10 font-sans text-base text-foreground">
                    {settings.customCurrencySymbol}
                  </Text>
                  <Text className="font-mono text-sm text-foreground-muted">
                    {settings.customCurrencyCode || 'Custom'}
                  </Text>
                </Pressable>
              ) : null}
              <Pressable
                accessibilityRole="button"
                onPress={() => {
                  setCurrencyOpen(false);
                  setCustomSymbol(settings.customCurrencySymbol);
                  setCustomCode(settings.customCurrencyCode);
                  setCustomOpen(true);
                }}
                className="mt-2 flex-row items-center justify-center gap-2 rounded-2xl border border-dashed border-border py-3 active:opacity-70"
              >
                <Ionicons name="add" size={18} color={palette.brand} />
                <Text className="font-sans-medium text-brand">
                  {settings.customCurrencySymbol
                    ? 'Edit custom currency'
                    : 'Add custom currency'}
                </Text>
              </Pressable>
            </ScrollView>
          </View>
        </View>
      </Modal>

      <Modal
        visible={customOpen}
        transparent
        animationType="fade"
        onRequestClose={() => setCustomOpen(false)}
      >
        <View className="flex-1 items-center justify-center bg-black/60 px-6">
          <View className="w-full rounded-3xl border border-border bg-card p-4">
            <Text className="pb-3 font-sans-bold text-lg text-foreground">
              Custom currency
            </Text>
            <View className="gap-1.5">
              <Text className="font-sans-medium text-sm text-foreground">
                Symbol
              </Text>
              <TextInput
                value={customSymbol}
                onChangeText={setCustomSymbol}
                placeholder="e.g. ₽"
                placeholderTextColor={palette.foregroundMuted}
                className="rounded-2xl border border-border bg-background-elevated px-4 py-3 font-mono text-base text-foreground"
              />
            </View>
            <View className="mt-3 gap-1.5">
              <Text className="font-sans-medium text-sm text-foreground">
                Code
              </Text>
              <TextInput
                value={customCode}
                onChangeText={setCustomCode}
                placeholder="e.g. RUB"
                placeholderTextColor={palette.foregroundMuted}
                autoCapitalize="characters"
                className="rounded-2xl border border-border bg-background-elevated px-4 py-3 font-mono text-base text-foreground"
              />
            </View>
            <View className="mt-4 flex-row gap-2">
              <Pressable
                accessibilityRole="button"
                onPress={() => setCustomOpen(false)}
                className="flex-1 items-center rounded-xl border border-border bg-background-elevated py-3 active:opacity-80"
              >
                <Text className="font-sans-semibold text-sm text-foreground">
                  Cancel
                </Text>
              </Pressable>
              <Pressable
                accessibilityRole="button"
                onPress={() => {
                  const symbol = customSymbol.trim();
                  const code = customCode.trim();
                  if (!symbol || !code) {
                    return;
                  }
                  void update({
                    currency: 'custom',
                    customCurrencySymbol: symbol,
                    customCurrencyCode: code,
                  });
                  setCustomOpen(false);
                }}
                className="flex-1 items-center rounded-xl bg-brand py-3 active:opacity-80"
              >
                <Text className="font-sans-semibold text-sm text-on-brand">
                  Save
                </Text>
              </Pressable>
            </View>
          </View>
        </View>
      </Modal>
    </SafeAreaView>
  );
}