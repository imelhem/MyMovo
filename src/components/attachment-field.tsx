import Ionicons from '@expo/vector-icons/Ionicons';
import { useState } from 'react';
import { Alert, Image, Pressable, Text, View } from 'react-native';

import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { removeAttachmentPhoto, saveAttachmentPhoto } from '@/utils/photo';

type AttachmentFieldProps = {
  label?: string;
  value: string[];
  onChange: (uris: string[]) => void;
};

export function parseAttachments(raw: string | null): string[] {
  if (!raw) {
    return [];
  }
  try {
    const parsed: unknown = JSON.parse(raw);
    if (Array.isArray(parsed)) {
      return parsed.filter(
        (u): u is string => typeof u === 'string' && u !== '',
      );
    }
  } catch {
    // legacy plain uri
    if (raw.trim() !== '') {
      return [raw];
    }
  }
  return [];
}

/**
 * Photo attachments with camera/library pick, thumbnails and remove.
 * Stored by the form as a JSON array of uris.
 */
export function AttachmentField({
  label,
  value,
  onChange,
}: AttachmentFieldProps) {
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
  const [busy, setBusy] = useState(false);
  const title =
    label ??
    (value.length > 0
      ? t('common.attachments.title', { count: value.length })
      : t('common.attachments.none'));

  async function pick(fromCamera: boolean) {
    const ImagePicker = await import('expo-image-picker');
    const permission = fromCamera
      ? await ImagePicker.requestCameraPermissionsAsync()
      : await ImagePicker.requestMediaLibraryPermissionsAsync();
    if (!permission.granted) {
      Alert.alert(
        t('common.permissions.required'),
        fromCamera
          ? t('common.permissions.cameraAccess')
          : t('common.permissions.photoAccess'),
      );
      return;
    }
    try {
      const result = fromCamera
        ? await ImagePicker.launchCameraAsync({
            mediaTypes: ['images'],
            quality: 0.8,
          })
        : await ImagePicker.launchImageLibraryAsync({
            mediaTypes: ['images'],
            quality: 0.8,
          });
      if (result.canceled) {
        return;
      }
      setBusy(true);
      const saved = await saveAttachmentPhoto(result.assets[0].uri);
      onChange([...value, saved]);
    } catch {
      Alert.alert(
        t('common.permissions.couldNotAddPhoto'),
        t('common.permissions.tryAnother'),
      );
    } finally {
      setBusy(false);
    }
  }

  function promptAdd() {
    Alert.alert(t('common.attachments.add'), undefined, [
      {
        text: t('common.attachments.takePhoto'),
        onPress: () => void pick(true),
      },
      {
        text: t('common.attachments.chooseFromLibrary'),
        onPress: () => void pick(false),
      },
      { text: t('common.attachments.cancel'), style: 'cancel' },
    ]);
  }

  function handleRemove(uri: string) {
    removeAttachmentPhoto(uri);
    onChange(value.filter((u) => u !== uri));
  }

  return (
    <View className="gap-1.5">
      <Text className="font-sans-medium text-sm text-foreground">{title}</Text>
      <View className="flex-row flex-wrap gap-2">
        {value.map((uri) => (
          <View key={uri} className="relative">
            <Image
              source={{ uri }}
              className="h-[72px] w-[72px] rounded-2xl border border-border"
            />
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('common.attachments.remove')}
              onPress={() => handleRemove(uri)}
              className={`absolute -top-2 h-7 w-7 items-center justify-center rounded-full bg-danger active:opacity-80 ${
                isRTL ? '-left-2' : '-right-2'
              }`}
            >
              <Ionicons name="close" size={14} color="#FFFFFF" />
            </Pressable>
          </View>
        ))}
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.attachments.add')}
          onPress={promptAdd}
          disabled={busy}
          className="h-[72px] w-[72px] items-center justify-center rounded-2xl border border-dashed border-border bg-card active:opacity-70"
        >
          <Ionicons
            name={busy ? 'hourglass-outline' : 'camera-outline'}
            size={24}
            color={palette.foregroundMuted}
          />
        </Pressable>
      </View>
    </View>
  );
}
