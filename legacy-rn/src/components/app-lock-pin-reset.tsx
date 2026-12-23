import { useRef, useState } from 'react';
import {
  Alert,
  Keyboard,
  Modal,
  Platform,
  Pressable,
  ScrollView,
  TextInput,
  View,
} from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { ThemeScope } from '@/components/theme-scope';
import { useKeyboardOverlap } from '@/hooks/useKeyboardOverlap';
import { useFocusedInputScroll } from '@/hooks/useFocusedInputScroll';
import { BrandText as Text } from '@/components/brand-text';
import { useSession } from '@/context/session';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';

export function AppLockPinReset({
  userId,
  onReset,
}: {
  userId: number;
  onReset?: () => void;
}) {
  const { resetPin } = useSession();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const [open, setOpen] = useState(false);
  const [pin, setPin] = useState('');
  const [confirmation, setConfirmation] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const insets = useSafeAreaInsets();
  const newPinInput = useRef<TextInput>(null);
  const confirmPinInput = useRef<TextInput>(null);
  const submitting = useRef(false);
  const { viewRef, overlap, onLayout } = useKeyboardOverlap(open);
  const { scrollRef, ensureVisible, focus, blur, onScroll } =
    useFocusedInputScroll();
  if (Platform.OS === 'web') return null;

  function clear() {
    Keyboard.dismiss();
    setPin('');
    setConfirmation('');
    setError(null);
    setOpen(false);
  }
  async function submit() {
    if (submitting.current) return;
    submitting.current = true;
    Keyboard.dismiss();
    setBusy(true);
    setError(null);
    try {
      const result = await resetPin(
        userId,
        pin,
        confirmation,
        t('maintenance.lock.resetPrompt'),
      );
      if (result === 'reset') {
        clear();
        onReset?.();
        Alert.alert(t('maintenance.lock.resetSuccess'));
      } else {
        setError(t(`maintenance.lock.${result}`));
      }
    } catch {
      setError(t('maintenance.lock.resetFailed'));
    } finally {
      submitting.current = false;
      setBusy(false);
    }
  }
  return (
    <View className="gap-3 pt-4">
      {!open ? (
        <Pressable
          accessibilityRole="button"
          onPress={() => setOpen(true)}
          className="items-center py-3"
        >
          <Text className="font-sans-medium text-brand">
            {t('maintenance.lock.resetPin')}
          </Text>
        </Pressable>
      ) : null}
      <Modal
        visible={open}
        transparent
        animationType="fade"
        onRequestClose={() => {
          if (!submitting.current) clear();
        }}
      >
        <ThemeScope className="flex-1">
          <View
            ref={viewRef}
            collapsable={false}
            onLayout={onLayout}
            style={{ paddingBottom: overlap, paddingTop: insets.top + 16 }}
            className="flex-1 justify-center bg-black/60 px-4"
          >
            <View
              style={{ maxHeight: '100%', flexShrink: 1 }}
              className="rounded-3xl border border-border bg-card"
            >
              <ScrollView
                ref={scrollRef}
                onLayout={ensureVisible}
                onScroll={onScroll}
                scrollEventThrottle={16}
                style={{ flexShrink: 1 }}
                keyboardShouldPersistTaps="handled"
                keyboardDismissMode="on-drag"
                contentContainerStyle={{
                  padding: 20,
                  paddingBottom: Math.max(insets.bottom, 20),
                  gap: 12,
                }}
              >
                <Text
                  accessibilityRole="header"
                  className="font-sans-bold text-xl text-foreground"
                >
                  {t('maintenance.users.appLock')}
                </Text>
                <Text className="font-sans text-sm text-foreground-muted">
                  {t('maintenance.lock.resetHint')}
                </Text>
                {[
                  {
                    label: t('maintenance.lock.newPin'),
                    value: pin,
                    onChange: setPin,
                    inputRef: newPinInput,
                    next: true,
                  },
                  {
                    label: t('maintenance.lock.confirmPin'),
                    value: confirmation,
                    onChange: setConfirmation,
                    inputRef: confirmPinInput,
                    next: false,
                  },
                ].map((field) => (
                  <View key={field.label} className="gap-1">
                    <Text className="font-sans-medium text-sm text-foreground">
                      {field.label}
                    </Text>
                    <TextInput
                      ref={field.inputRef}
                      accessibilityLabel={field.label}
                      onFocus={() => focus(field.inputRef.current)}
                      onBlur={() => blur(field.inputRef.current)}
                      returnKeyType={field.next ? 'next' : 'done'}
                      submitBehavior={field.next ? 'submit' : 'blurAndSubmit'}
                      onSubmitEditing={() => {
                        if (field.next) confirmPinInput.current?.focus();
                        else Keyboard.dismiss();
                      }}
                      value={field.value}
                      onChangeText={field.onChange}
                      editable={!busy}
                      keyboardType="number-pad"
                      secureTextEntry
                      maxLength={12}
                      placeholder="••••"
                      placeholderTextColor={palette.foregroundMuted}
                      className="rounded-2xl border border-border bg-card px-4 py-3 font-mono text-lg text-foreground"
                    />
                  </View>
                ))}
                {error ? (
                  <Text
                    accessibilityRole="alert"
                    className="font-sans text-sm text-danger"
                  >
                    {error}
                  </Text>
                ) : null}
                <View className="flex-row gap-3">
                  <Pressable
                    accessibilityRole="button"
                    disabled={busy}
                    onPress={clear}
                    className="flex-1 items-center rounded-xl border border-border py-3"
                  >
                    <Text className="font-sans-medium text-foreground">
                      {t('common.cancel')}
                    </Text>
                  </Pressable>
                  <Pressable
                    accessibilityRole="button"
                    accessibilityState={{ disabled: busy, busy }}
                    disabled={busy}
                    onPress={() => void submit()}
                    className="flex-1 items-center rounded-xl bg-brand py-3"
                  >
                    <Text className="font-sans-semibold text-on-brand">
                      {t(
                        busy
                          ? 'maintenance.lock.verifying'
                          : 'maintenance.lock.resetPin',
                      )}
                    </Text>
                  </Pressable>
                </View>
              </ScrollView>
            </View>
          </View>
        </ThemeScope>
      </Modal>
    </View>
  );
}
