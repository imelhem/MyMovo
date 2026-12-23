import { ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { LanguageSelector } from '@/components/language-selector';
import { ScreenHeader } from '@/components/screen-header';
import { useAppTranslation } from '@/i18n/useAppTranslation';

export default function LanguageScreen() {
  const { t } = useAppTranslation();

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="px-4">
        <ScreenHeader title={t('settings.language.title')} backTo="/settings" />
      </View>

      <ScrollView contentContainerClassName="gap-3 p-4 pb-8">
        <View className="rounded-3xl border border-border bg-card px-3 py-2">
          <LanguageSelector />
        </View>
        <Text className="px-1 font-sans text-sm text-foreground-muted">
          {t('settings.language.description')}
        </Text>
      </ScrollView>
    </SafeAreaView>
  );
}
