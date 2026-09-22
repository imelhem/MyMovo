import Ionicons from '@expo/vector-icons/Ionicons';
import { useState } from 'react';
import { Alert, Image, Pressable, Text, View } from 'react-native';

import { useAppTheme } from '@/context/settings';
import {
  removeAttachmentPhoto,
  saveAttachmentPhoto,
} from '@/utils/photo';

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
      return parsed.filter((u): u is string => typeof u === 'string' && u !== '');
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
  label = 'Attachments',
  value,
  onChange,
}: AttachmentFieldProps) {
  const { palette } = useAppTheme();
  const [busy, setBusy] = useState(false);

  async function pick(fromCamera: boolean) {
    const ImagePicker = await import('expo-image-picker');
    const permission = fromCamera
      ? await ImagePicker.requestCameraPermissionsAsync()
      : await ImagePicker.requestMediaLibraryPermissionsAsync();
    if (!permission.granted) {
      Alert.alert(
        'Permission required',
        fromCamera
          ? 'Camera access is needed to take a photo.'
          : 'Photo access is needed to attach a photo.',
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
      Alert.alert('Could not add photo', 'Please try another one.');
    } finally {
      setBusy(false);
    }
  }

  function promptAdd() {
    Alert.alert('Add attachment', undefined, [
      { text: 'Take photo', onPress: () => void pick(true) },
      { text: 'Choose from library', onPress: () => void pick(false) },
      { text: 'Cancel', style: 'cancel' },
    ]);
  }

  function handleRemove(uri: string) {
    removeAttachmentPhoto(uri);
    onChange(value.filter((u) => u !== uri));
  }

  return (
    <View className="gap-1.5">
      <Text className="font-sans-medium text-sm text-foreground">
        {label}
        {value.length > 0 ? ` (${value.length})` : ''}
      </Text>
      <View className="flex-row flex-wrap gap-2">
        {value.map((uri) => (
          <View key={uri} className="relative">
            <Image
              source={{ uri }}
              className="h-[72px] w-[72px] rounded-2xl border border-border"
            />
            <Pressable
              accessibilityRole="button"
              accessibilityLabel="Remove attachment"
              onPress={() => handleRemove(uri)}
              className="absolute -right-2 -top-2 h-7 w-7 items-center justify-center rounded-full bg-danger active:opacity-80"
            >
              <Ionicons name="close" size={14} color="#FFFFFF" />
            </Pressable>
          </View>
        ))}
        <Pressable
          accessibilityRole="button"
          accessibilityLabel="Add attachment"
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
