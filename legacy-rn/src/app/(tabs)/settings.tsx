import { usePurchases } from '@/purchases/context';
import { AdPrivacyOptions } from '@/ads/privacy-options';
import { BrandText as Text } from '@/components/brand-text';
import { shareApp } from '@/utils/share-app';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import { useState, type ReactNode } from 'react';
import { Pressable, ScrollView, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { useAppTheme } from '@/context/settings';
import { useSession } from '@/context/session';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { LANGUAGE_NAMES } from '@/i18n/types';
import { useScaledFontSize } from '@/hooks/useDynamicType';
import { MainTabsHeader } from '@/components/main-tabs-header';

type RowProps = {
  icon: keyof typeof Ionicons.glyphMap;
  label: string;
  sublabel?: string;
  onPress: () => void;
};

function SettingsRow({ icon, label, sublabel, onPress }: RowProps) {
  const { palette } = useAppTheme();
  const { isRTL } = useAppTranslation();
  const labelSize = useScaledFontSize(16, { max: 20 }); // base -> lg max
  const sublabelSize = useScaledFontSize(13, { max: 16 }); // sm -> base max

  return (
    <Pressable
      accessibilityRole="button"
      onPress={onPress}
      className="flex-row items-center gap-3 rounded-2xl px-2 py-3 active:opacity-70"
    >
      <View className="h-10 w-10 items-center justify-center rounded-xl bg-background-elevated">
        <Ionicons name={icon} size={20} color={palette.brand} />
      </View>
      <View className="flex-1">
        <Text
          style={{ fontSize: labelSize }}
          className="font-sans-medium text-foreground"
        >
          {label}
        </Text>
        {sublabel ? (
          <Text
            style={{ fontSize: sublabelSize }}
            className="font-sans text-foreground-muted"
          >
            {sublabel}
          </Text>
        ) : null}
      </View>
      <Ionicons
        name={isRTL ? 'chevron-back' : 'chevron-forward'}
        size={18}
        color={palette.foregroundMuted}
      />
    </Pressable>
  );
}

function Section({ title, children }: { title: string; children: ReactNode }) {
  const sectionTitleSize = useScaledFontSize(11, { max: 13 }); // xs -> sm max

  return (
    <View className="gap-1">
      <Text
        style={{ fontSize: sectionTitleSize }}
        className="px-2 pb-1 font-sans-medium uppercase tracking-wider text-foreground-muted"
      >
        {title}
      </Text>
      <View className="rounded-3xl border border-border bg-card px-3 py-2">
        {children}
      </View>
    </View>
  );
}

export default function SettingsScreen() {
  const [shareNotice, setShareNotice] = useState('');
  const [sharing, setSharing] = useState(false);
  const router = useRouter();
  const { hasPro, supported } = usePurchases();
  const { t, language } = useAppTranslation();
  const { can, user } = useSession();
  const { palette } = useAppTheme();
  const canManageUsers = can('manageUsers');
  const canManageSettings = can('manageSettings');

  return (
    <SafeAreaView edges={['bottom']} className="flex-1 bg-background">
      <MainTabsHeader title={t('settings.title')} showVehicleSelector={false} />
      <ScrollView contentContainerClassName="gap-5 p-4 pb-16">
        <AdPrivacyOptions />
        {supported ? (
          <Section title="myMovo Pro">
            <SettingsRow
              icon="sparkles-outline"
              label={t(hasPro ? 'settings.pro.active' : 'settings.pro.upgrade')}
              sublabel={t('settings.pro.features')}
              onPress={() => router.push('/pro')}
            />
          </Section>
        ) : null}
        <Section title={t('settings.general')}>
          <SettingsRow
            icon="options"
            label={t('settings.rows.settings')}
            sublabel={t('settings.rows.settingsHint')}
            onPress={() => router.push('/app-settings')}
          />
          <SettingsRow
            icon="language-outline"
            label={t('settings.language.label')}
            sublabel={LANGUAGE_NAMES[language]}
            onPress={() => router.push('/language')}
          />
          {user ? (
            <View className="flex-row items-center gap-3 px-2 py-3">
              <View className="h-10 w-10 items-center justify-center rounded-xl bg-background-elevated">
                <Ionicons
                  name="person-circle-outline"
                  size={20}
                  color={palette.brand}
                />
              </View>
              <View className="flex-1">
                <Text className="font-sans-medium text-foreground">
                  {user.name}
                </Text>
                <Text className="font-sans text-sm text-foreground-muted">
                  {t(`maintenance.users.role.${user.role}`)}
                </Text>
              </View>
            </View>
          ) : null}
        </Section>

        <Section title={t('settings.vehicle')}>
          <SettingsRow
            icon="shield-checkmark-outline"
            label={t('maintenance.safety.title')}
            sublabel={t('maintenance.safety.settingsHint')}
            onPress={() => router.push('/safety-checks')}
          />
          <SettingsRow
            icon="bus"
            label={t('vehicles.detail.garage')}
            sublabel={t('maintenance.fleet.subtitle')}
            onPress={() => router.push('/garage')}
          />
          <SettingsRow
            icon="people"
            label={t('maintenance.drivers.title')}
            sublabel={t('maintenance.drivers.subtitle')}
            /**
             * `navigate`, not `push`: the maintenance screens share one Stack
             * inside the "maintenance" tab, so pushing left stale siblings
             * behind and back could land on an unrelated screen. The
             * `from` param tells the screen it was opened from here.
             */
            onPress={() =>
              router.navigate({
                pathname: '/maintenance/drivers',
                params: { from: 'settings' },
              })
            }
          />
          <SettingsRow
            icon="construct"
            label={t('settings.rows.serviceHistory')}
            sublabel={t('settings.rows.serviceHistoryHint')}
            onPress={() =>
              router.navigate({
                pathname: '/maintenance',
                params: { from: 'settings' },
              })
            }
          />
          <SettingsRow
            icon="notifications"
            label={t('maintenance.unified.dashboardTitle')}
            sublabel={t('maintenance.unified.scopeHint')}
            /**
             * The reminders screen is also the "Reminders" tab. The `from`
             * param tells it that it was opened from here, so it can show a
             * back button that returns to Settings.
             */
            onPress={() =>
              router.navigate({
                pathname: '/maintenance/reminders',
                params: { from: 'settings' },
              })
            }
          />
          <SettingsRow
            icon="shield-checkmark-outline"
            label={t('insurance.title')}
            sublabel={t('insurance.list.entryHint')}
            onPress={() => router.push('/insurance')}
          />
        </Section>

        <Section title={t('settings.manage')}>
          {canManageUsers ? (
            <SettingsRow
              icon="lock-closed-outline"
              label={t('maintenance.users.appLock')}
              sublabel={t('maintenance.users.appLockHint')}
              onPress={() => router.push('/users')}
            />
          ) : null}
          <SettingsRow
            icon="library-outline"
            label={t('settings.rows.appAssets')}
            sublabel={t('settings.rows.appAssetsHint')}
            onPress={() => router.push('/manage-data')}
          />
          <SettingsRow
            icon="checkbox-outline"
            label={t('settings.rows.checklists')}
            sublabel={t('settings.rows.checklistsHint')}
            onPress={() => router.push('/checklists')}
          />
        </Section>

        <Section title={t('settings.data')}>
          {/* One row, not two: export and restore are two halves of the same
              screen, and two rows with the same label and destination just
              looked like a duplicate. Reports live in the Reports tab. */}
          {canManageSettings ? (
            <SettingsRow
              icon="cloud-upload-outline"
              label={t('settings.rows.exportData')}
              sublabel={t('settings.rows.exportDataHint')}
              onPress={() => router.push('/backup')}
            />
          ) : null}
        </Section>

        <Section title={t('settings.about')}>
          <SettingsRow
            icon="share-social-outline"
            label={t('settings.rows.shareApp')}
            sublabel={shareNotice || t('settings.rows.shareAppHint')}
            onPress={() => {
              if (sharing) return;
              setSharing(true);
              setShareNotice('');
              void shareApp(t('settings.rows.shareMessage'))
                .then((result) => {
                  if (result === 'copied')
                    setShareNotice(t('settings.rows.linkCopied'));
                })
                .catch(() => setShareNotice(t('settings.rows.shareFailed')))
                .finally(() => setSharing(false));
            }}
          />
          <SettingsRow
            icon="information-circle-outline"
            label={t('settings.rows.aboutVehico')}
            sublabel={t('common.appSlogan')}
            onPress={() => router.push('/about')}
          />
          <SettingsRow
            icon="document-text-outline"
            label={t('about.rows.privacyPolicy')}
            sublabel={t('about.rows.privacyPolicyHint')}
            onPress={() => router.push('/privacy')}
          />
        </Section>
      </ScrollView>
    </SafeAreaView>
  );
}
