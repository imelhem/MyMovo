import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import { Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { LanguageSelector } from '@/components/language-selector';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';

export default function LanguageScreen() {
  const router = useRouter();
  const { t, isRTL } = useAppTranslation();
  const { palette } = useAppTheme();

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="flex-row items-center gap-3 px-4 pb-2 pt-4">
        <Text className="flex-1 font-sans-bold text-2xl text-foreground">
          {t('settings.language.title')}
        </Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.close')}
          onPress={() => {
            if (router.canGoBack()) {
              router.back();
            } else {
              router.replace('/settings');
            }
          }}
          hitSlop={8}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
        >
          <Ionicons
            name={isRTL ? 'chevron-forward' : 'chevron-back'}
            size={22}
            color={palette.foreground}
          />
        </Pressable>
      </View>

      <ScrollView contentContainerClassName="gap-3 p-4 pb-8">
        <View className="rounded-3xl border border-border bg-card px-3 py-2">
          <LanguageSelector />
        </View>
        <Text className="px-1 font-sans text-sm text-foreground-muted">
          {t('settings.language.description')}
        </Text>
        <Text className="px-1 font-sans text-sm text-foreground-muted">
          {t('settings.language.restartNote')}
        </Text>
      </ScrollView>
    </SafeAreaView>
  );
}
