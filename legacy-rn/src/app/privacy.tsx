import { AdPrivacyOptions } from '@/ads/privacy-options';
import { BrandText as Text } from '@/components/brand-text';
import { ScrollView, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { ScreenHeader } from '@/components/screen-header';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { appVersionLabel } from '@/utils/app-version';

type PolicySectionId =
  | 'summary'
  | 'where'
  | 'collection'
  | 'noTracking'
  | 'access'
  | 'photos'
  | 'notifications'
  | 'purchases'
  | 'backups'
  | 'permissions'
  | 'deletion'
  | 'multiDevice'
  | 'children'
  | 'changes';

/**
 * The policy is a long read, so it is split across two screens: `/about` holds
 * the short version and links here. Section order lives in code, not in the
 * locale files, so a translator cannot accidentally reorder the policy.
 * Each id resolves to `about.policy.sections.<id>.title` / `.body`.
 */
const POLICY_SECTIONS: PolicySectionId[] = [
  'summary',
  'where',
  'collection',
  'noTracking',
  'access',
  'photos',
  'notifications',
  'purchases',
  'backups',
  'permissions',
  'deletion',
  'multiDevice',
  'children',
  'changes',
];

export default function PrivacyScreen() {
  const { t } = useAppTranslation();

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="px-4">
        <ScreenHeader title={t('about.policy.title')} backTo="/settings" />
      </View>

      <ScrollView contentContainerClassName="gap-4 p-4 pb-8">
        <Text className="font-sans text-sm leading-5 text-foreground">
          {t('about.policy.intro')}
        </Text>

        <AdPrivacyOptions />

        {POLICY_SECTIONS.map((id) => (
          <View
            key={id}
            className="gap-2 rounded-3xl border border-border bg-card p-4"
          >
            <Text className="font-sans-semibold text-base text-foreground">
              {t(`about.policy.sections.${id}.title`)}
            </Text>
            <Text className="font-sans text-sm leading-5 text-foreground-muted">
              {t(`about.policy.sections.${id}.body`)}
            </Text>
          </View>
        ))}

        <Text className="px-2 text-center font-sans text-xs text-foreground-muted">
          {t('about.policy.effectiveDate')}
        </Text>
      </ScrollView>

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
    </SafeAreaView>
  );
}
