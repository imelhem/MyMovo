import { AppBrandTitle } from '@/components/app-brand-title';
import { BrandText as Text } from '@/components/brand-text';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import type { ReactNode } from 'react';
import { Image, Pressable, ScrollView, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { appVersion } from '@/backup';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { ScreenHeader } from '@/components/screen-header';
import { appVersionLabel } from '@/utils/app-version';

type HighlightId = 'local' | 'noCollection' | 'noAccounts' | 'noTracking';

/**
 * Privacy highlights in reading order. Each id resolves to
 * `about.highlights.<id>` in every locale file, so adding a language needs
 * no change here.
 */
const HIGHLIGHTS: { id: HighlightId; icon: keyof typeof Ionicons.glyphMap }[] =
  [
    { id: 'local', icon: 'phone-portrait-outline' },
    { id: 'noCollection', icon: 'cloud-offline-outline' },
    { id: 'noAccounts', icon: 'person-remove-outline' },
    { id: 'noTracking', icon: 'shield-checkmark-outline' },
  ];

function Section({ title, children }: { title: string; children: ReactNode }) {
  return (
    <View className="gap-1">
      <Text className="px-2 pb-1 font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
        {title}
      </Text>
      <View className="gap-1 rounded-3xl border border-border bg-card px-3 py-2">
        {children}
      </View>
    </View>
  );
}

export default function AboutScreen() {
  const router = useRouter();
  const { t, isRTL } = useAppTranslation();
  const { palette } = useAppTheme();

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="px-4">
        <ScreenHeader title={t('about.title')} backTo="/settings" />
      </View>

      <ScrollView contentContainerClassName="gap-5 p-4 pb-8">
        <View className="items-center gap-2 rounded-3xl border border-border bg-card px-4 py-6">
          <View className="h-16 w-16 items-center justify-center rounded-2xl bg-background-elevated">
            <Image
              source={require('../../assets/images/mymovo-icon.png')}
              style={{ width: 64, height: 64 }}
            />
          </View>
          <AppBrandTitle className="font-sans-bold text-2xl text-foreground" />
          <Text className="px-4 text-center font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
            {t('common.appSlogan')}
          </Text>
          <Text className="px-2 text-center font-sans text-sm leading-5 text-foreground-muted">
            {t('about.tagline')}
          </Text>
          <Text className="mt-1 rounded-full bg-background-elevated px-3 py-1 font-mono text-xs text-foreground-muted">
            {t('settings.rows.version', { version: appVersion() })}
          </Text>
        </View>

        <Section title={t('about.sections.privacy')}>
          <Text className="px-2 pb-1 pt-2 font-sans text-sm text-foreground-muted">
            {t('about.highlightsIntro')}
          </Text>
          {HIGHLIGHTS.map((highlight) => (
            <View key={highlight.id} className="flex-row gap-3 px-2 py-3">
              <View className="h-10 w-10 items-center justify-center rounded-xl bg-background-elevated">
                <Ionicons
                  name={highlight.icon}
                  size={20}
                  color={palette.brand}
                />
              </View>
              <View className="flex-1">
                <Text className="font-sans-medium text-foreground">
                  {t(`about.highlights.${highlight.id}.title`)}
                </Text>
                <Text className="mt-0.5 font-sans text-sm leading-5 text-foreground-muted">
                  {t(`about.highlights.${highlight.id}.body`)}
                </Text>
              </View>
            </View>
          ))}
          <Pressable
            accessibilityRole="button"
            onPress={() => router.push('/privacy')}
            className="flex-row items-center gap-3 rounded-2xl px-2 py-3 active:opacity-70"
          >
            <View className="h-10 w-10 items-center justify-center rounded-xl bg-background-elevated">
              <Ionicons
                name="document-text-outline"
                size={20}
                color={palette.brand}
              />
            </View>
            <View className="flex-1">
              <Text className="font-sans-medium text-foreground">
                {t('about.rows.privacyPolicy')}
              </Text>
              <Text className="font-sans text-sm text-foreground-muted">
                {t('about.rows.privacyPolicyHint')}
              </Text>
            </View>
            <Ionicons
              name={isRTL ? 'chevron-back' : 'chevron-forward'}
              size={18}
              color={palette.foregroundMuted}
            />
          </Pressable>
        </Section>

        {/* Footer */}
        <View className="mt-10 px-4 pb-16">
          <View className="h-px w-full bg-border" />
          <View className="mt-6 flex-row items-center justify-center gap-4 px-4">
            <Text className="font-sans text-xs text-foreground-muted">
              {t('common.appName')}
            </Text>
            <Text className="font-sans text-xs text-foreground-muted">
              {appVersionLabel()}
            </Text>
          </View>
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}
