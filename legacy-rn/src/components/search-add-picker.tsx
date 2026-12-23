import Ionicons from '@expo/vector-icons/Ionicons';
import { useRef, useState } from 'react';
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

import { ThemeScope } from '@/components/theme-scope';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';

export type PickerOption = { id: string; name: string };
export const normalizePickerName = (name: string) =>
  name.trim().replace(/\s+/g, ' ');
export const pickerNameKey = (name: string) =>
  normalizePickerName(name).toLocaleLowerCase();

type Props = {
  title: string;
  items: PickerOption[];
  selectedIds: string[];
  multiple?: boolean;
  loading?: boolean;
  onClose: () => void;
  onChoose: (item: PickerOption) => void;
  /** Enter and plus select an existing match without toggling it off. */
  onConfirm: (item: PickerOption) => void;
  onCreate: (name: string) => Promise<PickerOption | null>;
  onClear?: () => void;
};

/** One input serves as both the list filter and the new-item name. */
export function SearchAddPicker({
  title,
  items,
  selectedIds,
  multiple,
  loading,
  onClose,
  onChoose,
  onConfirm,
  onCreate,
  onClear,
}: Props) {
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
  const [query, setQuery] = useState('');
  const [busy, setBusy] = useState(false);
  const [failed, setFailed] = useState(false);
  const submitting = useRef(false);
  const input = useRef<TextInput>(null);
  const clean = normalizePickerName(query);
  const exact = items.find(
    (item) => pickerNameKey(item.name) === pickerNameKey(query),
  );
  const filtered = items.filter((item) =>
    pickerNameKey(item.name).includes(pickerNameKey(query)),
  );
  const row = 'row' as const;

  async function submit() {
    if (!clean || loading || submitting.current) return;
    submitting.current = true;
    setBusy(true);
    setFailed(false);
    try {
      const chosen = exact ?? (await onCreate(clean));
      if (!chosen) {
        setFailed(true);
        return;
      }
      onConfirm(chosen);
      if (multiple) {
        setQuery('');
        input.current?.focus();
      } else onClose();
    } catch {
      setFailed(true);
    } finally {
      submitting.current = false;
      setBusy(false);
    }
  }

  return (
    <Modal visible transparent animationType="fade" onRequestClose={onClose}>
      <ThemeScope className="flex-1">
        <KeyboardAvoidingView
          behavior={Platform.OS === 'ios' ? 'padding' : undefined}
          className="flex-1 items-center justify-center bg-black/60 px-5 py-8"
        >
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('common.close')}
            onPress={onClose}
            className="absolute inset-0"
          />
          <View
            accessibilityViewIsModal
            className="max-h-[85%] w-full max-w-[560px] rounded-2xl border border-border bg-card p-4"
          >
            <View
              className="mb-4 items-center gap-3"
              style={{ flexDirection: row }}
            >
              <Text
                accessibilityRole="header"
                className="flex-1 font-sans-semibold text-xl text-foreground"
              >
                {title}
              </Text>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('common.close')}
                onPress={onClose}
                className="h-11 w-11 items-center justify-center rounded-xl bg-background-elevated"
              >
                <Ionicons
                  name="close"
                  size={21}
                  color={palette.foregroundMuted}
                />
              </Pressable>
            </View>
            <View
              className="items-center gap-2 rounded-xl border border-border bg-card px-3"
              style={{ flexDirection: row }}
            >
              <Ionicons
                name="search-outline"
                size={19}
                color={palette.foregroundMuted}
              />
              <TextInput
                ref={input}
                accessibilityLabel={t('common.listSelect.searchOrAddFor', {
                  label: title,
                })}
                value={query}
                onChangeText={(value) => {
                  setQuery(value);
                  setFailed(false);
                }}
                placeholder={t('common.listSelect.searchOrAdd')}
                placeholderTextColor={palette.foregroundMuted}
                autoFocus
                autoCapitalize="words"
                returnKeyType="done"
                blurOnSubmit={false}
                onKeyPress={(event) => {
                  if (event.nativeEvent.key === 'Enter')
                    event.stopPropagation();
                }}
                onSubmitEditing={(event) => {
                  event.preventDefault();
                  event.stopPropagation();
                  void submit();
                }}
                editable={!busy}
                style={{ textAlign: isRTL ? 'right' : 'left' }}
                className="min-h-12 min-w-0 flex-1 font-sans text-base text-foreground"
              />
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={
                  exact
                    ? t('common.listSelect.useExisting', { name: exact.name })
                    : t('common.listSelect.addNewFor', { label: title })
                }
                accessibilityState={{ disabled: !clean || busy || loading }}
                disabled={!clean || busy || loading}
                onPress={() => void submit()}
                className="h-10 w-10 items-center justify-center rounded-lg bg-brand"
                style={{ opacity: !clean || busy || loading ? 0.4 : 1 }}
              >
                <Ionicons
                  name={exact ? 'checkmark' : 'add'}
                  size={23}
                  color={palette.onBrand}
                />
              </Pressable>
            </View>
            {multiple && selectedIds.length > 0 && (
              <View
                style={{ flexDirection: row }}
                className="flex-wrap gap-2 pt-3"
              >
                {items
                  .filter((item) => selectedIds.includes(item.id))
                  .map((item) => (
                    <Pressable
                      key={item.id}
                      accessibilityRole="button"
                      accessibilityLabel={`${t('common.remove')}: ${item.name}`}
                      disabled={busy}
                      onPress={() => onChoose(item)}
                      style={{ flexDirection: row }}
                      className="min-h-11 items-center gap-2 rounded-full border border-brand bg-card px-3 py-2"
                    >
                      <Text className="font-sans-medium text-sm text-brand">
                        {item.name}
                      </Text>
                      <Ionicons name="close" size={18} color={palette.brand} />
                    </Pressable>
                  ))}
              </View>
            )}
            <Text className="px-1 pb-3 pt-2 font-sans text-xs text-foreground-muted">
              {busy || loading
                ? t('common.loading')
                : exact
                  ? t('common.listSelect.existingHint')
                  : t('common.listSelect.searchOrAddHint')}
            </Text>
            {failed ? (
              <Text
                accessibilityRole="alert"
                className="pb-3 font-sans text-sm text-danger"
              >
                {t('common.listSelect.saveFailed')}
              </Text>
            ) : null}
            <ScrollView
              keyboardShouldPersistTaps="handled"
              nestedScrollEnabled
              contentContainerStyle={{ gap: 4 }}
            >
              {onClear && selectedIds.length > 0 ? (
                <Pressable
                  accessibilityRole="button"
                  disabled={busy}
                  onPress={onClear}
                  className="min-h-12 items-center gap-3 rounded-xl px-3 py-3"
                  style={{ flexDirection: row }}
                >
                  <Ionicons
                    name="close-circle-outline"
                    size={21}
                    color={palette.foregroundMuted}
                  />
                  <Text className="flex-1 font-sans text-sm text-foreground-muted">
                    {t('common.listSelect.clearSelection')}
                  </Text>
                </Pressable>
              ) : null}
              {!loading && filtered.length === 0 ? (
                <Text className="px-3 py-5 font-sans text-sm text-foreground-muted">
                  {t('common.listSelect.noMatches')}
                </Text>
              ) : null}
              {filtered.map((item) => {
                const selected = selectedIds.includes(item.id);
                return (
                  <Pressable
                    key={item.id}
                    accessibilityRole={multiple ? 'checkbox' : 'radio'}
                    accessibilityState={
                      multiple
                        ? { checked: selected, disabled: busy }
                        : { checked: selected, selected, disabled: busy }
                    }
                    disabled={busy}
                    onPress={() => {
                      onChoose(item);
                      if (!multiple) onClose();
                    }}
                    className={`min-h-12 items-center gap-3 rounded-xl px-3 py-3 ${selected ? 'bg-brand/10' : 'active:bg-background-elevated'}`}
                    style={{ flexDirection: row }}
                  >
                    <View
                      className={`h-6 w-6 items-center justify-center border ${multiple ? 'rounded-md' : 'rounded-full'} ${selected ? 'border-brand bg-brand' : 'border-border'}`}
                    >
                      {selected ? (
                        <Ionicons
                          name="checkmark"
                          size={15}
                          color={palette.onBrand}
                        />
                      ) : null}
                    </View>
                    <Text className="flex-1 font-sans text-base text-foreground">
                      {item.name}
                    </Text>
                  </Pressable>
                );
              })}
            </ScrollView>
            <Pressable
              accessibilityRole="button"
              onPress={onClose}
              className="mt-4 min-h-12 items-center justify-center rounded-xl bg-background-elevated px-4"
            >
              <Text className="font-sans-semibold text-base text-foreground">
                {t('common.done')}
                {multiple && selectedIds.length > 0
                  ? ` (${selectedIds.length})`
                  : ''}
              </Text>
            </Pressable>
          </View>
        </KeyboardAvoidingView>
      </ThemeScope>
    </Modal>
  );
}
