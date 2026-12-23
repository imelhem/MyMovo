import { downloadAttachment, shareAttachment } from '@/utils/attachment-export';
import Ionicons from '@expo/vector-icons/Ionicons';
import * as ImagePicker from 'expo-image-picker';
import { Image } from 'expo-image';
import { useEffect, useRef, useState } from 'react';
import { Alert, Modal, Platform, Pressable, Text, View } from 'react-native';

import { ThemeScope } from '@/components/theme-scope';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { removeAttachmentPhoto, saveAttachmentPhoto } from '@/utils/photo';

export function parseAttachments(raw: string | null | undefined): string[] {
  if (!raw?.trim()) return [];
  try {
    const parsed: unknown = JSON.parse(raw);
    const values = Array.isArray(parsed)
      ? parsed
      : typeof parsed === 'string'
        ? [parsed]
        : [];
    return [
      ...new Set(
        values.filter(
          (uri): uri is string => typeof uri === 'string' && uri.trim() !== '',
        ),
      ),
    ];
  } catch {
    return [raw];
  }
}

type Props = {
  label?: string;
  value: string[];
  onChange?: (uris: string[]) => void;
  readOnly?: boolean;
  onBusyChange?: (busy: boolean) => void;
};

/** Photo receipts stay local; removing one changes the draft, not the saved file. */
export function AttachmentField({
  label,
  value,
  onChange,
  onBusyChange,
  readOnly = false,
}: Props) {
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
  const [busy, setBusy] = useState(false);
  const [failed, setFailed] = useState(false);
  const [preview, setPreview] = useState<string | null>(null);
  const [brokenPreviews, setBrokenPreviews] = useState<string[]>([]);
  const [exporting, setExporting] = useState(false);
  const [exportMessage, setExportMessage] = useState('');
  const exportLock = useRef(false);
  async function exportAttachment(uri: string, share: boolean) {
    if (exportLock.current) return;
    exportLock.current = true;
    setExporting(true);
    setExportMessage('');
    try {
      const result = share
        ? await shareAttachment(uri)
        : await downloadAttachment(uri);
      if (mounted.current && result !== 'cancelled')
        setExportMessage(
          t(
            result === 'unavailable'
              ? 'common.attachments.shareUnavailable'
              : result === 'saved'
                ? 'common.attachments.downloaded'
                : !share && Platform.OS === 'ios'
                  ? 'common.attachments.saveWithFiles'
                  : 'common.attachments.shared',
          ),
        );
    } catch {
      if (mounted.current)
        setExportMessage(t('common.attachments.exportFailed'));
    } finally {
      exportLock.current = false;
      if (mounted.current) setExporting(false);
    }
  }
  function attachmentActions(uri: string) {
    return readOnly ? (
      <View className="mt-2 flex-row flex-wrap gap-2">
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.attachments.download')}
          disabled={exporting}
          onPress={() => void exportAttachment(uri, false)}
          className="min-h-10 flex-row items-center gap-1 rounded-lg border border-border px-2 py-2"
        >
          <Ionicons name="download-outline" size={16} color={palette.brand} />
          <Text className="font-sans-semibold text-xs text-brand">
            {t('common.attachments.download')}
          </Text>
        </Pressable>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.attachments.share')}
          disabled={exporting}
          onPress={() => void exportAttachment(uri, true)}
          className="min-h-10 flex-row items-center gap-1 rounded-lg border border-border px-2 py-2"
        >
          <Ionicons
            name="share-social-outline"
            size={16}
            color={palette.brand}
          />
          <Text className="font-sans-semibold text-xs text-brand">
            {t('common.attachments.share')}
          </Text>
        </Pressable>
      </View>
    ) : null;
  }

  const latest = useRef(value);
  const mounted = useRef(true);
  const working = useRef(false);
  useEffect(() => {
    latest.current = value;
  }, [value]);
  useEffect(() => {
    mounted.current = true;
    return () => {
      mounted.current = false;
    };
  }, []);

  function setWorking(next: boolean) {
    working.current = next;
    if (mounted.current) {
      setBusy(next);
      onBusyChange?.(next);
    }
  }

  async function pick(fromCamera: boolean) {
    if (working.current) return;
    const saved: string[] = [];
    setFailed(false);
    try {
      if (Platform.OS !== 'web') setWorking(true);
      if (fromCamera) {
        const permission = await ImagePicker.requestCameraPermissionsAsync();
        if (!permission.granted) {
          Alert.alert(
            t('common.permissions.required'),
            t('common.permissions.cameraAccess'),
          );
          return;
        }
      }
      // On web this call must run directly from the user's click, without a
      // permission/import await. Do not lock the form while the browser dialog
      // is open: some browsers never resolve the picker promise on cancellation.
      const result = await (fromCamera
        ? ImagePicker.launchCameraAsync({
            mediaTypes: ['images'],
            quality: 0.8,
          })
        : ImagePicker.launchImageLibraryAsync({
            mediaTypes: ['images'],
            quality: 0.8,
            allowsMultipleSelection: true,
          }));
      if (result.canceled || !result.assets?.length || !mounted.current) return;
      setWorking(true);
      for (const asset of result.assets) {
        if (asset.uri) saved.push(await saveAttachmentPhoto(asset.uri));
      }
      if (!mounted.current) {
        saved.forEach(removeAttachmentPhoto);
        return;
      }
      const next = [...new Set([...latest.current, ...saved])];
      latest.current = next;
      onChange?.(next);
    } catch {
      saved.forEach(removeAttachmentPhoto);
      if (mounted.current) {
        setFailed(true);
        Alert.alert(
          t('common.permissions.couldNotAddPhoto'),
          t('common.permissions.tryAnother'),
        );
      }
    } finally {
      setWorking(false);
    }
  }

  const title =
    label ??
    (value.length
      ? t('common.attachments.title', { count: value.length })
      : t('common.attachments.none'));
  return (
    <View className="gap-2">
      <Text className="font-sans-medium text-sm text-foreground">{title}</Text>
      <View className="flex-row flex-wrap gap-3">
        {value.map((uri) => (
          <View
            key={uri}
            className="relative"
            style={readOnly ? { width: 160 } : undefined}
          >
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('common.attachments.preview')}
              onPress={() => setPreview(uri)}
            >
              {brokenPreviews.includes(uri) ? (
                <View
                  style={{
                    width: readOnly ? 160 : 72,
                    height: readOnly ? 120 : 72,
                  }}
                  className="items-center justify-center gap-2 rounded-xl border border-border bg-background-elevated"
                >
                  <Ionicons
                    name="image-outline"
                    size={28}
                    color={palette.foregroundMuted}
                  />
                  <Text className="px-2 text-center font-sans text-xs text-foreground-muted">
                    {t('common.attachments.unavailable')}
                  </Text>
                </View>
              ) : (
                <Image
                  onError={() =>
                    setBrokenPreviews((current) =>
                      current.includes(uri) ? current : [...current, uri],
                    )
                  }
                  source={uri}
                  style={{
                    height: readOnly ? 120 : 72,
                    width: readOnly ? 160 : 72,
                    borderRadius: 12,
                    borderWidth: 1,
                    borderColor: palette.border,
                  }}
                  contentFit="cover"
                  cachePolicy="memory-disk"
                />
              )}
              {readOnly && (
                <Text className="mt-1 font-sans text-xs text-foreground-muted">
                  {t('common.attachments.preview')}
                </Text>
              )}
            </Pressable>
            {attachmentActions(uri)}
            {!readOnly ? (
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('common.attachments.remove')}
                disabled={busy}
                onPress={() => {
                  const next = latest.current.filter((item) => item !== uri);
                  latest.current = next;
                  onChange?.(next);
                }}
                hitSlop={8}
                className={`absolute -top-1 h-7 w-7 items-center justify-center rounded-full bg-danger ${isRTL ? '-left-1' : '-right-1'}`}
              >
                <Ionicons name="close" size={14} color={palette.onBrand} />
              </Pressable>
            ) : null}
          </View>
        ))}
        {!readOnly ? (
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('common.attachments.add')}
            accessibilityState={{ busy, disabled: busy }}
            disabled={busy}
            onPress={() => void pick(false)}
            className="h-[72px] w-[72px] items-center justify-center rounded-xl border border-dashed border-border bg-card"
          >
            <Ionicons
              name={busy ? 'hourglass-outline' : 'image-outline'}
              size={25}
              color={palette.brand}
            />
          </Pressable>
        ) : null}
        {!readOnly && Platform.OS !== 'web' ? (
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('common.attachments.takePhoto')}
            disabled={busy}
            onPress={() => void pick(true)}
            className="h-[72px] w-[72px] items-center justify-center rounded-xl border border-dashed border-border bg-card"
          >
            <Ionicons
              name="camera-outline"
              size={25}
              color={palette.foregroundMuted}
            />
          </Pressable>
        ) : null}
      </View>
      {!!exportMessage && (
        <Text
          accessibilityRole="alert"
          className="font-sans text-xs text-foreground-muted"
        >
          {exportMessage}
        </Text>
      )}
      {failed ? (
        <Text
          accessibilityRole="alert"
          className="font-sans text-xs text-danger"
        >
          {t('common.permissions.tryAnother')}
        </Text>
      ) : null}
      {busy ? (
        <Text className="font-sans text-xs text-foreground-muted">
          {t('common.saving')}
        </Text>
      ) : null}
      {preview ? (
        <Modal
          transparent
          visible
          animationType="fade"
          onRequestClose={() => setPreview(null)}
        >
          <ThemeScope className="flex-1 bg-background p-6">
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('common.close')}
              onPress={() => setPreview(null)}
              className="mt-8 h-12 w-12 items-center justify-center self-end rounded-full bg-card"
            >
              <Ionicons name="close" size={26} color={palette.foreground} />
            </Pressable>
            <Image
              source={preview}
              onError={() =>
                setExportMessage(t('common.attachments.unavailable'))
              }
              style={{ flex: 1, width: '100%' }}
              contentFit="contain"
            />
            {attachmentActions(preview)}
            {!!exportMessage && (
              <Text className="mt-2 font-sans text-sm text-foreground-muted">
                {exportMessage}
              </Text>
            )}
          </ThemeScope>
        </Modal>
      ) : null}
    </View>
  );
}
