import { RadioPressable } from '@/components/radio-pressable';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import {
  useEffect,
  useMemo,
  useRef,
  useState,
  type ComponentProps,
  type ReactNode,
  type RefObject,
} from 'react';
import {
  Animated,
  Easing,
  Keyboard,
  Modal,
  Platform,
  Pressable,
  ScrollView,
  Text,
  TextInput,
  View,
} from 'react-native';
import {
  SafeAreaView,
  useSafeAreaInsets,
} from 'react-native-safe-area-context';

import {
  CURRENCIES,
  DATE_FORMATS,
  EFFICIENCY_UNITS,
  FILL_UNITS,
  currencySymbolFor,
  type AppSettings,
  type FillUnit,
} from '@/db/settings';
import { useFocusedInputScroll } from '@/hooks/useFocusedInputScroll';
import { useKeyboardOverlap } from '@/hooks/useKeyboardOverlap';
import { ThemeScope } from '@/components/theme-scope';
import { useAppSettings } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { LANGUAGE_NAMES } from '@/i18n/types';
import { hexWithAlpha, type Palette } from '@/lib/theme';
import {
  odometerUnitSuffix,
  formatMoney,
  formatKm,
  formatFillAmount,
  fillUnitSuffix,
  formatEfficiency,
  ltrIsolate,
} from '@/utils/format';
import { ScreenHeader } from '@/components/screen-header';
import { todayISO } from '@/utils/date';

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
      <View
        accessibilityRole="radiogroup"
        accessibilityLabel={label}
        className="flex-row rounded-full bg-background-elevated p-1"
      >
        {options.map((option) => {
          const active = option.key === value;
          return (
            <RadioPressable
              key={option.key}
              checked={active}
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
            </RadioPressable>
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
  const { isRTL } = useAppTranslation();
  return (
    <Pressable
      accessibilityRole={disabled ? undefined : 'button'}
      accessibilityState={{ disabled }}
      disabled={disabled}
      onPress={onPress}
      className={`flex-row items-center gap-3 py-3 ${disabled ? 'opacity-40' : ''}`}
    >
      <Text className="flex-1 font-sans text-base text-foreground">
        {label}
      </Text>
      <Text className="font-mono text-sm text-foreground-muted">{value}</Text>
      {badge ? (
        <View className="rounded-full bg-background-elevated px-2 py-0.5">
          <Text className="font-sans-medium text-xs text-foreground-muted">
            {badge}
          </Text>
        </View>
      ) : null}
      <Ionicons
        name={isRTL ? 'chevron-back' : 'chevron-forward'}
        size={16}
        color={palette.foregroundMuted}
      />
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
    <RadioPressable
      checked={selected}
      onPress={onPress}
      className="flex-row items-center gap-3 rounded-2xl px-4 py-3 active:opacity-70"
    >
      <View
        className="h-8 w-8 items-center justify-center rounded-full"
        style={{
          backgroundColor: selected
            ? hexWithAlpha(palette.brand, 0.2)
            : palette.backgroundElevated,
        }}
      >
        <Ionicons
          name={selected ? 'checkmark' : icon}
          size={16}
          color={selected ? palette.brand : palette.foregroundMuted}
        />
      </View>
      <Text
        className="flex-1 font-sans text-base"
        style={{
          color: palette.foreground,
          fontWeight: selected ? '600' : '400',
        }}
      >
        {label}
      </Text>
    </RadioPressable>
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
          value
            ? 'border-brand bg-brand'
            : 'border-border bg-background-elevated'
        }`}
      >
        {value ? <Ionicons name="checkmark" size={16} color="#12161A" /> : null}
      </View>
      <View className="flex-1">
        <Text className="font-sans text-base text-foreground">{label}</Text>
        {hint ? (
          <Text className="font-sans text-sm text-foreground-muted">
            {hint}
          </Text>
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
  closeLabel,
  scrollRef,
  onScrollLayout,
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
  closeLabel: string;
  scrollRef?: RefObject<ScrollView | null>;
  onScrollLayout?: () => void;
}) {
  const { viewRef, overlap, onLayout } = useKeyboardOverlap(visible);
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
      navigationBarTranslucent
      onRequestClose={onClose}
    >
      <ThemeScope className="flex-1">
        <View
          ref={viewRef}
          collapsable={false}
          onLayout={onLayout}
          style={{ paddingBottom: overlap }}
          className="flex-1 justify-end bg-black/50"
        >
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={closeLabel}
            onPress={onClose}
            className="absolute inset-0"
          />
          <Animated.View
            // Surface colors come from the palette rather than classNames: a
            // sheet that fails to resolve `bg-card` renders fully transparent.
            style={{
              backgroundColor: palette.card,
              borderTopColor: palette.border,
              borderTopWidth: 1,
              borderTopLeftRadius: 20,
              borderTopRightRadius: 20,
              paddingBottom: Math.max(bottomInset, 16),
              maxHeight: '100%',
              flexShrink: 1,
              transform: [{ translateY: slide }],
            }}
          >
            <View className="items-center pt-3">
              <View
                className="h-1 w-10 rounded-full"
                style={{ backgroundColor: palette.border }}
              />
            </View>
            <Text className="px-4 pb-1 pt-3 font-sans-semibold text-lg text-foreground">
              {title}
            </Text>
            <ScrollView
              ref={scrollRef}
              onLayout={onScrollLayout}
              className="max-h-80"
              style={{ flexShrink: 1 }}
              keyboardShouldPersistTaps="handled"
              keyboardDismissMode="on-drag"
            >
              {content ?? (
                <View accessibilityRole="radiogroup" accessibilityLabel={title}>
                  {options?.map((option) => (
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
                </View>
              )}
            </ScrollView>
          </Animated.View>
        </View>
      </ThemeScope>
    </Modal>
  );
}

type SheetKey = 'date' | 'currency' | 'fill' | 'efficiency';

export default function SettingsScreen() {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { settings, palette, update } = useAppSettings();
  const { t, language } = useAppTranslation();
  const [advanceKm, setAdvanceKm] = useState(
    String(settings.reminderAdvanceKm),
  );
  const [reminderTime, setReminderTime] = useState(settings.reminderTime);
  const [openSheet, setOpenSheet] = useState<SheetKey | null>(null);
  const {
    viewRef: pageKeyboardRef,
    overlap: pageKeyboardOverlap,
    onLayout: measurePageKeyboard,
  } = useKeyboardOverlap(openSheet === null);
  const {
    scrollRef: settingsScrollRef,
    ensureVisible: ensureSettingVisible,
    focus: focusSetting,
    blur: blurSetting,
    onScroll: onSettingsScroll,
  } = useFocusedInputScroll();
  const advanceInput = useRef<TextInput>(null);
  const notificationTimeInput = useRef<TextInput>(null);
  const [customAddOpen, setCustomAddOpen] = useState(false);
  const [customSymbol, setCustomSymbol] = useState(
    settings.customCurrencySymbol,
  );
  const [customCode, setCustomCode] = useState(settings.customCurrencyCode);
  const currencyScroll = useRef<ScrollView>(null);
  const codeInput = useRef<TextInput>(null);
  const symbolInput = useRef<TextInput>(null);
  const [currencySubmitted, setCurrencySubmitted] = useState(false);
  const focusedCurrencyField = useRef<'symbol' | 'code' | null>(null);
  const fieldOffsets = useRef({ symbol: 0, code: 0 });
  const scrollCurrencyField = () => {
    const field = focusedCurrencyField.current;
    if (field)
      currencyScroll.current?.scrollTo({
        y: fieldOffsets.current[field],
        animated: true,
      });
  };
  const focusCurrencyField = (field: 'symbol' | 'code') => {
    focusedCurrencyField.current = field;
    scrollCurrencyField();
  };

  const currencyCodeLabel =
    settings.currency === 'custom'
      ? settings.customCurrencyCode || t('settings.currency.custom')
      : settings.currency;

  // The symbol and the space are bidi-neutral, so inside an RTL paragraph the
  // "$ USD" pair can render reordered. LRI…PDI pins the whole value to LTR.
  const currencyValue = `\u2066${currencySymbolFor(settings)} ${currencyCodeLabel}\u2069`;

  const fillLabelFor = (key: FillUnit): string => {
    switch (key) {
      case 'liter':
        return t('settings.fillUnits.liter');
      case 'gallon_us':
        return t('settings.fillUnits.gallonUs');
      case 'gallon_imperial':
        return t('settings.fillUnits.gallonImperial');
      case 'kg':
        return t('settings.fillUnits.kg');
      case 'm3':
        return t('settings.fillUnits.m3');
      case 'gge':
        return t('settings.fillUnits.gge');
    }
  };

  const fillLabel = fillLabelFor(settings.fillUnit);

  const fillOptions = FILL_UNITS.map((f) => ({
    key: f.key,
    label: fillLabelFor(f.key),
  }));

  const efficiencyLabel =
    EFFICIENCY_UNITS.find((e) => e.key === settings.efficiencyUnit)?.label ??
    settings.efficiencyUnit;

  function set<K extends keyof AppSettings>(key: K, value: AppSettings[K]) {
    void update({ [key]: value });
  }

  const closeSheet = () => {
    Keyboard.dismiss();
    focusedCurrencyField.current = null;
    setOpenSheet(null);
    setCurrencySubmitted(false);
  };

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
          <View
            className="gap-1.5"
            onLayout={(event) => {
              fieldOffsets.current.symbol = event.nativeEvent.layout.y;
            }}
          >
            <Text className="font-sans-medium text-sm text-foreground">
              {t('settings.currency.symbol')}
            </Text>
            <TextInput
              ref={symbolInput}
              accessibilityLabel={t('settings.currency.symbol')}
              accessibilityHint={
                currencySubmitted && !customSymbol.trim()
                  ? t('settings.currency.symbolRequired')
                  : undefined
              }
              {...(Platform.OS === 'web'
                ? {
                    'aria-invalid': currencySubmitted && !customSymbol.trim(),
                    'aria-describedby':
                      currencySubmitted && !customSymbol.trim()
                        ? 'currency-symbol-error'
                        : undefined,
                  }
                : {})}
              onFocus={() => focusCurrencyField('symbol')}
              returnKeyType="next"
              submitBehavior="submit"
              onSubmitEditing={() => codeInput.current?.focus()}
              value={customSymbol}
              onChangeText={setCustomSymbol}
              placeholder={t('settings.currency.symbolPlaceholder')}
              placeholderTextColor={palette.foregroundMuted}
              className="rounded-2xl border border-border bg-background-elevated px-4 py-3 font-mono text-base text-foreground"
            />
            {currencySubmitted && !customSymbol.trim() ? (
              <Text
                accessibilityRole="alert"
                nativeID="currency-symbol-error"
                className="font-sans text-sm text-foreground"
              >
                {t('settings.currency.symbolRequired')}
              </Text>
            ) : null}
          </View>
          <View
            className="gap-1.5"
            onLayout={(event) => {
              fieldOffsets.current.code = event.nativeEvent.layout.y;
            }}
          >
            <Text className="font-sans-medium text-sm text-foreground">
              {t('settings.currency.code')}
            </Text>
            <TextInput
              ref={codeInput}
              accessibilityLabel={t('settings.currency.code')}
              accessibilityHint={
                currencySubmitted && !customCode.trim()
                  ? t('settings.currency.codeRequired')
                  : undefined
              }
              {...(Platform.OS === 'web'
                ? {
                    'aria-invalid': currencySubmitted && !customCode.trim(),
                    'aria-describedby':
                      currencySubmitted && !customCode.trim()
                        ? 'currency-code-error'
                        : undefined,
                  }
                : {})}
              onFocus={() => focusCurrencyField('code')}
              returnKeyType="done"
              onSubmitEditing={Keyboard.dismiss}
              value={customCode}
              onChangeText={setCustomCode}
              placeholder={t('settings.currency.codePlaceholder')}
              placeholderTextColor={palette.foregroundMuted}
              autoCapitalize="characters"
              className="rounded-2xl border border-border bg-background-elevated px-4 py-3 font-mono text-base text-foreground"
            />
            {currencySubmitted && !customCode.trim() ? (
              <Text
                accessibilityRole="alert"
                nativeID="currency-code-error"
                className="font-sans text-sm text-foreground"
              >
                {t('settings.currency.codeRequired')}
              </Text>
            ) : null}
          </View>
          <View className="flex-row gap-2 pt-1">
            <Pressable
              accessibilityRole="button"
              onPress={() => {
                setCustomSymbol(settings.customCurrencySymbol);
                setCustomCode(settings.customCurrencyCode);
                Keyboard.dismiss();
                focusedCurrencyField.current = null;
                setCustomAddOpen(false);
              }}
              className="flex-1 items-center rounded-xl border border-border bg-background-elevated py-3 active:opacity-80"
            >
              <Text className="font-sans-semibold text-sm text-foreground">
                {t('common.cancel')}
              </Text>
            </Pressable>
            <Pressable
              accessibilityRole="button"
              onPress={() => {
                const symbol = customSymbol.trim();
                const code = customCode.trim();
                setCurrencySubmitted(true);
                if (!symbol || !code) {
                  (!symbol ? symbolInput : codeInput).current?.focus();
                  return;
                }
                void update({
                  currency: 'custom',
                  customCurrencySymbol: symbol,
                  customCurrencyCode: code,
                });
                Keyboard.dismiss();
                focusedCurrencyField.current = null;
                setCustomAddOpen(false);
              }}
              className="flex-1 items-center rounded-xl bg-brand py-3 active:opacity-80"
            >
              <Text className="font-sans-semibold text-sm text-on-brand">
                {t('common.add')}
              </Text>
            </Pressable>
          </View>
        </View>
      ) : (
        <View
          accessibilityRole="radiogroup"
          accessibilityLabel={t('settings.currency.label')}
        >
          {CURRENCIES.map((c) => {
            const isSelected = settings.currency === c.code;
            return (
              <RadioPressable
                key={c.code}
                checked={isSelected}
                onPress={() => {
                  set('currency', c.code);
                  setOpenSheet(null);
                }}
                className="flex-row items-center gap-3 rounded-2xl px-2 py-3 active:opacity-70"
              >
                <View
                  className="h-9 w-9 items-center justify-center rounded-full"
                  style={{
                    backgroundColor: isSelected
                      ? hexWithAlpha(palette.brand, 0.2)
                      : palette.backgroundElevated,
                  }}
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
              </RadioPressable>
            );
          })}
          {settings.customCurrencySymbol ? (
            <RadioPressable
              checked={settings.currency === 'custom'}
              onPress={() => {
                set('currency', 'custom');
                setOpenSheet(null);
              }}
              className="flex-row items-center gap-3 rounded-2xl px-2 py-3 active:opacity-70"
            >
              <View
                style={{
                  backgroundColor:
                    settings.currency === 'custom'
                      ? hexWithAlpha(palette.brand, 0.2)
                      : palette.backgroundElevated,
                }}
                className="h-9 w-9 items-center justify-center rounded-full"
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
                {settings.customCurrencyCode || t('settings.currency.custom')}
              </Text>
            </RadioPressable>
          ) : null}
          <Pressable
            accessibilityRole="button"
            onPress={() => {
              setCustomSymbol(settings.customCurrencySymbol);
              setCustomCode(settings.customCurrencyCode);
              setCurrencySubmitted(false);
              setCustomAddOpen(true);
            }}
            className="mt-1 flex-row items-center justify-center gap-2 border-t border-dashed border-border py-3 active:opacity-70"
          >
            <Ionicons name="add" size={18} color={palette.brand} />
            <Text className="font-sans-medium text-brand">
              {settings.customCurrencySymbol
                ? t('settings.currency.editCustom')
                : t('settings.currency.addCustom')}
            </Text>
          </Pressable>
        </View>
      )}
    </View>
  );

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="px-4">
        <ScreenHeader title={t('settings.title')} backTo="/settings" />
      </View>

      <View
        ref={pageKeyboardRef}
        collapsable={false}
        onLayout={measurePageKeyboard}
        style={{ paddingBottom: pageKeyboardOverlap }}
        className="flex-1"
      >
        <ScrollView
          ref={settingsScrollRef}
          onLayout={ensureSettingVisible}
          onScroll={onSettingsScroll}
          scrollEventThrottle={16}
          keyboardShouldPersistTaps="handled"
          keyboardDismissMode="on-drag"
          contentContainerClassName="gap-5 p-4 pb-16"
        >
          <Section title={t('settings.formats')}>
            <SegmentedRow
              label={t('settings.theme.label')}
              options={[
                { key: 'light', label: t('settings.theme.light') },
                { key: 'dark', label: t('settings.theme.dark') },
                { key: 'auto', label: t('settings.theme.auto') },
              ]}
              value={settings.theme}
              onChange={(theme) => set('theme', theme)}
            />
            <PickerRow
              label={t('settings.language.label')}
              value={LANGUAGE_NAMES[language]}
              palette={palette}
              onPress={() => router.push('/language')}
            />
            <PickerRow
              label={t('settings.dateFormat.label')}
              value={settings.dateFormat}
              palette={palette}
              onPress={() => setOpenSheet('date')}
            />
            <PickerRow
              label={t('settings.currency.label')}
              value={currencyValue}
              palette={palette}
              onPress={() => setOpenSheet('currency')}
            />
            <CheckRow
              label={t('settings.decimals.threeDigits')}
              hint={t('settings.decimals.threeDigitsHint')}
              value={settings.showThreeDecimals}
              onChange={(v) => set('showThreeDecimals', v)}
            />
            <CheckRow
              label={t('settings.decimals.displayDigits')}
              hint={t('settings.decimals.displayDigitsHint')}
              value={settings.showDecimalDigits}
              onChange={(v) => set('showDecimalDigits', v)}
            />
          </Section>

          <Section title={t('settings.units')}>
            <View className="pb-1">
              <View className="flex-row items-center gap-3 py-3 opacity-60">
                <Text className="flex-1 font-sans text-base text-foreground">
                  {t('settings.odometer.label')}
                </Text>
                <Text className="font-mono text-sm text-foreground-muted">
                  {settings.odometerUnit.toUpperCase()}
                </Text>
                <View className="rounded-full bg-background-elevated px-2 py-0.5">
                  <Text className="font-sans-medium text-xs text-foreground-muted">
                    {t('settings.odometer.default')}
                  </Text>
                </View>
              </View>
              <Text className="pb-2 font-sans text-sm text-foreground-muted">
                {t('settings.odometer.hint')}
              </Text>
            </View>
            <PickerRow
              label={t('settings.fillUnits.label')}
              value={fillLabel}
              palette={palette}
              onPress={() => setOpenSheet('fill')}
            />
            <PickerRow
              label={t('settings.efficiency.label')}
              value={efficiencyLabel}
              palette={palette}
              onPress={() => setOpenSheet('efficiency')}
            />
          </Section>

          <Section title={t('settings.reminders')}>
            <View className="gap-1.5 py-2">
              <Text className="font-sans-medium text-sm text-foreground">
                {t('settings.remindersSection.advanceNotice', {
                  unit: odometerUnitSuffix(),
                })}
              </Text>
              <TextInput
                ref={advanceInput}
                accessibilityLabel={t(
                  'settings.remindersSection.advanceNotice',
                  { unit: odometerUnitSuffix() },
                )}
                onFocus={() => focusSetting(advanceInput.current)}
                onBlur={() => blurSetting(advanceInput.current)}
                returnKeyType="next"
                submitBehavior="submit"
                onSubmitEditing={() => notificationTimeInput.current?.focus()}
                value={advanceKm}
                onChangeText={(tx) => {
                  setAdvanceKm(tx);
                  const n = Number(tx);
                  if (Number.isFinite(n) && n >= 0) {
                    set('reminderAdvanceKm', n);
                  }
                }}
                placeholder={t('settings.remindersSection.advancePlaceholder')}
                placeholderTextColor={palette.foregroundMuted}
                keyboardType="number-pad"
                className="rounded-2xl border border-border bg-background-elevated px-4 py-3 font-mono text-base text-foreground"
              />
              <Text className="font-sans text-sm text-foreground-muted">
                {t('settings.remindersSection.advanceHint', {
                  value: advanceKm,
                  unit: odometerUnitSuffix(),
                })}
              </Text>
            </View>
            <View className="gap-1.5 py-2">
              <Text className="font-sans-medium text-sm text-foreground">
                {t('settings.remindersSection.bestTime')}
              </Text>
              <TextInput
                ref={notificationTimeInput}
                accessibilityLabel={t('settings.remindersSection.bestTime')}
                onFocus={() => focusSetting(notificationTimeInput.current)}
                onBlur={() => blurSetting(notificationTimeInput.current)}
                returnKeyType="done"
                onSubmitEditing={Keyboard.dismiss}
                value={reminderTime}
                onChangeText={(tx) => {
                  setReminderTime(tx);
                  if (/^([01]?\d|2[0-3]):[0-5]\d$/.test(tx.trim())) {
                    set('reminderTime', tx.trim());
                  }
                }}
                placeholder="09:00"
                placeholderTextColor={palette.foregroundMuted}
                className="rounded-2xl border border-border bg-background-elevated px-4 py-3 font-mono text-base text-foreground"
              />
              <Text className="font-sans text-sm text-foreground-muted">
                {t('settings.remindersSection.bestTimeHint')}
              </Text>
            </View>
            <CheckRow
              label={t('settings.remindersSection.refueling')}
              hint={t('settings.remindersSection.refuelingHint')}
              value={settings.reminderRefueling}
              onChange={(v) => set('reminderRefueling', v)}
            />
          </Section>

          <Text className="text-center font-sans text-xs text-foreground-muted">
            {t('settings.example', {
              example: [
                formatLabel(todayISO()),
                `${currencySymbolFor(settings)} ${currencyCodeLabel}`,
                formatMoney(1234.56),
                formatKm(12345.6, settings.odometerUnit),
                `${formatFillAmount(42.5)} ${fillUnitSuffix()}`,
                formatEfficiency(7.5),
              ]
                .map(ltrIsolate)
                .join(' · '),
            })}
          </Text>
        </ScrollView>
      </View>

      <OptionSheet
        visible={openSheet === 'date'}
        title={t('settings.dateFormat.title')}
        icon="calendar-outline"
        options={DATE_FORMATS.map((d) => ({ key: d, label: d }))}
        value={settings.dateFormat}
        onChange={(dateFormat) => set('dateFormat', dateFormat)}
        palette={palette}
        bottomInset={insets.bottom}
        closeLabel={t('common.close')}
        onClose={closeSheet}
      />
      <OptionSheet
        visible={openSheet === 'currency'}
        title={t('settings.currency.title')}
        icon="cash-outline"
        content={currencySheet}
        scrollRef={currencyScroll}
        onScrollLayout={scrollCurrencyField}
        palette={palette}
        bottomInset={insets.bottom}
        closeLabel={t('common.close')}
        onClose={closeSheet}
      />
      <OptionSheet
        visible={openSheet === 'fill'}
        title={t('settings.fillUnits.title')}
        icon="water-outline"
        options={fillOptions}
        value={settings.fillUnit}
        onChange={(fillUnit) => set('fillUnit', fillUnit)}
        palette={palette}
        bottomInset={insets.bottom}
        closeLabel={t('common.close')}
        onClose={closeSheet}
      />
      <OptionSheet
        visible={openSheet === 'efficiency'}
        title={t('settings.efficiency.title')}
        icon="speedometer-outline"
        options={EFFICIENCY_UNITS}
        value={settings.efficiencyUnit}
        onChange={(efficiencyUnit) => set('efficiencyUnit', efficiencyUnit)}
        palette={palette}
        bottomInset={insets.bottom}
        closeLabel={t('common.close')}
        onClose={closeSheet}
      />
    </SafeAreaView>
  );
}
