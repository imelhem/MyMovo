import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import { useEffect, useMemo, useState, type ComponentProps, type ReactNode } from 'react';
import {
  Animated,
  Easing,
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
} from '@/db/settings';
import { useAppSettings } from '@/context/settings';
import type { Palette } from '@/lib/theme';
import { odometerUnitSuffix } from '@/utils/format';

type IconName = ComponentProps<typeof Ionicons>['name'];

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

function SegmentedRow<T extends string>({
  label,
  options,
  value,
  onChange,
}: {
  label: string;
  options: { key: T; label: string }[];
  value: T;
  onChange: (key: T) => void;
}) {
  return (
    <View className="gap-1.5 py-2">
      <Text className="font-sans-medium text-sm text-foreground">{label}</Text>
      <View className="flex-row rounded-full bg-background-elevated p-1">
        {options.map((option) => {
          const active = option.key === value;
          return (
            <Pressable
              key={option.key}
              accessibilityRole="radio"
              accessibilityState={{ selected: active }}
              onPress={() => onChange(option.key)}
              className={`flex-1 items-center justify-center rounded-full py-2 ${
                active ? 'bg-brand' : ''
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

function PickerRow({
  label,
  value,
  disabled,
  badge,
  onPress,
  palette,
}: {
  label: string;
  value: ReactNode;
  disabled?: boolean;
  badge?: string;
  onPress?: () => void;
  palette: Palette;
}) {
  return (
    <Pressable
      accessibilityRole={disabled ? undefined : 'button'}
      accessibilityState={{ disabled }}
      disabled={disabled}
      onPress={onPress}
      className={`flex-row items-center gap-3 py-3 ${disabled ? 'opacity-40' : ''}`}
    >
      <Text className="flex-1 font-sans text-base text-foreground">{label}</Text>
      <Text className="font-mono text-sm text-foreground-muted">{value}</Text>
      {badge ? (
        <View className="rounded-full bg-background-elevated px-2 py-0.5">
          <Text className="font-sans-medium text-xs text-foreground-muted">
            {badge}
          </Text>
        </View>
      ) : null}
      <Ionicons name="chevron-forward" size={16} color={palette.foregroundMuted} />
    </Pressable>
  );
}

function OptionRow({
  palette,
  icon,
  label,
  selected,
  onPress,
}: {
  palette: Palette;
  icon: IconName;
  label: string;
  selected: boolean;
  onPress: () => void;
}) {
  return (
    <Pressable
      accessibilityRole="radio"
      accessibilityState={{ selected }}
      onPress={onPress}
      className="flex-row items-center gap-3 rounded-2xl px-4 py-3 active:opacity-70"
    >
      <View
        className={`h-8 w-8 items-center justify-center rounded-full ${
          selected ? 'bg-amber/20' : 'bg-background-elevated'
        }`}
      >
        <Ionicons
          name={selected ? 'checkmark' : icon}
          size={16}
          color={selected ? palette.brand : palette.foregroundMuted}
        />
      </View>
      <Text
        className={`flex-1 font-sans text-base ${
          selected ? 'font-sans-semibold text-foreground' : 'text-foreground'
        }`}
      >
        {label}
      </Text>
    </Pressable>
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

function OptionSheet<T extends string>({
  visible,
  title,
  icon,
  options,
  value,
  onChange,
  content,
  palette,
  bottomInset,
  onClose,
}: {
  visible: boolean;
  title: string;
  icon: IconName;
  options?: { key: T; label: string }[];
  value?: T;
  onChange?: (key: T) => void;
  content?: ReactNode;
  palette: Palette;
  bottomInset: number;
  onClose: () => void;
}) {
  const slide = useMemo(() => new Animated.Value(0), []);

  useEffect(() => {
    if (visible) {
      slide.setValue(60);
      Animated.timing(slide, {
        toValue: 0,
        duration: 220,
        easing: Easing.out(Easing.cubic),
        useNativeDriver: true,
      }).start();
    }
  }, [visible, slide]);

  return (
    <Modal
      visible={visible}
      transparent
      animationType="none"
      statusBarTranslucent
      onRequestClose={onClose}
    >
      <View className="flex-1 justify-end bg-black/50">
        <Pressable
          accessibilityRole="button"
          accessibilityLabel="Close"
          onPress={onClose}
          className="absolute inset-0"
        />
        <Animated.View
          className="rounded-t-[20px] border-t border-border bg-card"
          style={{
            paddingBottom: Math.max(bottomInset, 16),
            transform: [{ translateY: slide }],
          }}
        >
          <View className="items-center pt-3">
            <View className="h-1 w-10 rounded-full bg-border" />
          </View>
          <Text className="px-4 pb-1 pt-3 font-sans-semibold text-lg text-foreground">
            {title}
          </Text>
          <ScrollView className="max-h-80">
            {content ??
              options?.map((option) => (
                <OptionRow
                  key={option.key}
                  palette={palette}
                  icon={icon}
                  label={option.label}
                  selected={option.key === value}
                  onPress={() => {
                    onChange?.(option.key);
                    onClose();
                  }}
                />
              ))}
          </ScrollView>
        </Animated.View>
      </View>
    </Modal>
  );
}

type SheetKey = 'date' | 'currency' | 'fill' | 'efficiency';

export default function SettingsScreen() {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { settings, palette, update } = useAppSettings();
  const [advanceKm, setAdvanceKm] = useState(String(settings.reminderAdvanceKm));
  const [reminderTime, setReminderTime] = useState(settings.reminderTime);
  const [openSheet, setOpenSheet] = useState<SheetKey | null>(null);
  const [customAddOpen, setCustomAddOpen] = useState(false);
  const [customSymbol, setCustomSymbol] = useState(settings.customCurrencySymbol);
  const [customCode, setCustomCode] = useState(settings.customCurrencyCode);

  const currencyCodeLabel =
    settings.currency === 'custom'
      ? settings.customCurrencyCode || 'Custom'
      : settings.currency;

  const fillLabel =
    FILL_UNITS.find((f) => f.key === settings.fillUnit)?.label ?? settings.fillUnit;

  const efficiencyLabel =
    EFFICIENCY_UNITS.find((e) => e.key === settings.efficiencyUnit)?.label ??
    settings.efficiencyUnit;

  function set<K extends keyof AppSettings>(key: K, value: AppSettings[K]) {
    void update({ [key]: value });
  }

  const closeSheet = () => setOpenSheet(null);

  const formatLabel = (iso: string): string => {
    const parts = iso.split('T')[0].split('-');
    const map: Record<string, string> = {
      'YYYY-MM-DD': `${parts[0]}-${parts[1]}-${parts[2]}`,
      'DD-MM-YYYY': `${parts[2]}-${parts[1]}-${parts[0]}`,
      'MM-DD-YYYY': `${parts[1]}-${parts[2]}-${parts[0]}`,
    };
    return map[settings.dateFormat] ?? iso;
  };

  const currencySheet = (
    <View className="px-2">
      {customAddOpen ? (
        <View className="gap-3 pb-2 pt-1">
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
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">Code</Text>
            <TextInput
              value={customCode}
              onChangeText={setCustomCode}
              placeholder="e.g. RUB"
              placeholderTextColor={palette.foregroundMuted}
              autoCapitalize="characters"
              className="rounded-2xl border border-border bg-background-elevated px-4 py-3 font-mono text-base text-foreground"
            />
          </View>
          <View className="flex-row gap-2 pt-1">
            <Pressable
              accessibilityRole="button"
              onPress={() => {
                setCustomSymbol(settings.customCurrencySymbol);
                setCustomCode(settings.customCurrencyCode);
                setCustomAddOpen(false);
              }}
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
                setCustomAddOpen(false);
              }}
              className="flex-1 items-center rounded-xl bg-brand py-3 active:opacity-80"
            >
              <Text className="font-sans-semibold text-sm text-on-brand">Add</Text>
            </Pressable>
          </View>
        </View>
      ) : (
        <View>
          {CURRENCIES.map((c) => {
            const isSelected = settings.currency === c.code;
            return (
              <Pressable
                key={c.code}
                accessibilityRole="radio"
                accessibilityState={{ selected: isSelected }}
                onPress={() => {
                  set('currency', c.code);
                  setOpenSheet(null);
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
                    color={isSelected ? palette.brand : palette.foregroundMuted}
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
                setOpenSheet(null);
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
              setCustomSymbol(settings.customCurrencySymbol);
              setCustomCode(settings.customCurrencyCode);
              setCustomAddOpen(true);
            }}
            className="mt-1 flex-row items-center justify-center gap-2 border-t border-dashed border-border py-3 active:opacity-70"
          >
            <Ionicons name="add" size={18} color={palette.brand} />
            <Text className="font-sans-medium text-brand">
              {settings.customCurrencySymbol
                ? 'Edit custom currency'
                : 'Add custom currency'}
            </Text>
          </Pressable>
        </View>
      )}
    </View>
  );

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
            <SegmentedRow
              label="Theme"
              options={[
                { key: 'light', label: 'Light' },
                { key: 'dark', label: 'Dark' },
                { key: 'auto', label: 'Auto' },
              ]}
              value={settings.theme}
              onChange={(theme) => set('theme', theme)}
            />
            <View className="py-1">
              <PickerRow
                label="Language"
                value="English"
                disabled
                badge="Soon"
                palette={palette}
              />
              <Text className="pb-2 pl-1 font-sans text-sm text-foreground-muted">
                Language selection is not available yet.
              </Text>
            </View>
            <PickerRow
              label="Date format"
              value={settings.dateFormat}
              palette={palette}
              onPress={() => setOpenSheet('date')}
            />
            <PickerRow
              label="Currency"
              value={`${currencySymbolFor(settings)} ${currencyCodeLabel}`}
              palette={palette}
              onPress={() => setOpenSheet('currency')}
            />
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
            <View className="pb-1">
              <View className="flex-row items-center gap-3 py-3 opacity-60">
                <Text className="flex-1 font-sans text-base text-foreground">
                  Odometer
                </Text>
                <Text className="font-mono text-sm text-foreground-muted">
                  {settings.odometerUnit.toUpperCase()}
                </Text>
                <View className="rounded-full bg-background-elevated px-2 py-0.5">
                  <Text className="font-sans-medium text-xs text-foreground-muted">
                    Default
                  </Text>
                </View>
              </View>
              <Text className="pb-2 font-sans text-sm text-foreground-muted">
                The odometer unit is saved with each car. Change it inside a car
                when adding or editing it.
              </Text>
            </View>
            <PickerRow
              label="Fill-up units"
              value={fillLabel}
              palette={palette}
              onPress={() => setOpenSheet('fill')}
            />
            <PickerRow
              label="Fuel efficiency"
              value={efficiencyLabel}
              palette={palette}
              onPress={() => setOpenSheet('efficiency')}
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

      <OptionSheet
        visible={openSheet === 'date'}
        title="Date format"
        icon="calendar-outline"
        options={DATE_FORMATS.map((d) => ({ key: d, label: d }))}
        value={settings.dateFormat}
        onChange={(dateFormat) => set('dateFormat', dateFormat)}
        palette={palette}
        bottomInset={insets.bottom}
        onClose={closeSheet}
      />
      <OptionSheet
        visible={openSheet === 'currency'}
        title="Currency"
        icon="cash-outline"
        content={currencySheet}
        palette={palette}
        bottomInset={insets.bottom}
        onClose={closeSheet}
      />
      <OptionSheet
        visible={openSheet === 'fill'}
        title="Fill-up units"
        icon="water-outline"
        options={FILL_UNITS}
        value={settings.fillUnit}
        onChange={(fillUnit) => set('fillUnit', fillUnit)}
        palette={palette}
        bottomInset={insets.bottom}
        onClose={closeSheet}
      />
      <OptionSheet
        visible={openSheet === 'efficiency'}
        title="Fuel efficiency"
        icon="speedometer-outline"
        options={EFFICIENCY_UNITS}
        value={settings.efficiencyUnit}
        onChange={(efficiencyUnit) => set('efficiencyUnit', efficiencyUnit)}
        palette={palette}
        bottomInset={insets.bottom}
        onClose={closeSheet}
      />
    </SafeAreaView>
  );
}