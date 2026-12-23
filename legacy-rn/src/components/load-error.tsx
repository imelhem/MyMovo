import { Pressable, Text, View } from 'react-native';
import { useAppTranslation } from '@/i18n/useAppTranslation';

export function LoadError({ onRetry }: { onRetry: () => void }) {
  const { t } = useAppTranslation();
  return (
    <View className="items-center justify-center gap-4 p-8">
      <Text
        accessibilityRole="alert"
        className="text-center font-sans text-foreground-muted"
      >
        {t('common.loadFailed')}
      </Text>
      <Pressable
        accessibilityRole="button"
        onPress={onRetry}
        className="rounded-2xl bg-brand px-6 py-3"
      >
        <Text className="font-sans-semibold text-on-brand">
          {t('common.retry')}
        </Text>
      </Pressable>
    </View>
  );
}
