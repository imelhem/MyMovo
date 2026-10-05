import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import type { ReactNode } from 'react';
import { Alert, Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { useAppTheme } from '@/context/settings';
import { useSession } from '@/context/session';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { LANGUAGE_NAMES } from '@/i18n/types';

type RowProps = {
  icon: keyof typeof Ionicons.glyphMap;
  label: string;
  sublabel?: string;
  onPress: () => void;
};

function SettingsRow({ icon, label, sublabel, onPress }: RowProps) {
  const { palette } = useAppTheme();
  const { isRTL } = useAppTranslation();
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
        <Text className="font-sans-medium text-foreground">{label}</Text>
        {sublabel ? (
          <Text className="font-sans text-sm text-foreground-muted">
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
  return (
    <View className="gap-1">
      <Text className="px-2 pb-1 font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
        {title}
      </Text>
      <View className="rounded-3xl border border-border bg-card px-3 py-2">
        {children}
      </View>
    </View>
  );
}

export default function SettingsScreen() {
  const router = useRouter();
  const { t, language } = useAppTranslation();
  const { can, user } = useSession();
  const { palette } = useAppTheme();
  const canManageUsers = can('manageUsers');
  const canManageSettings = can('manageSettings');

  return (
    <SafeAreaView edges={['top']} className="flex-1 bg-background">
      <View className="px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-2xl text-foreground">
          {t('settings.more')}
        </Text>
      </View>
      <ScrollView contentContainerClassName="gap-5 p-4 pb-16">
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
            icon="bus"
            label={t('maintenance.fleet.title')}
            sublabel={t('maintenance.fleet.subtitle')}
            onPress={() => router.push('/fleet')}
          />
          <SettingsRow
            icon="people"
            label={t('maintenance.drivers.title')}
            sublabel={t('maintenance.drivers.subtitle')}
            onPress={() => router.push('/maintenance/drivers')}
          />
          <SettingsRow
            icon="car-sport"
            label={t('settings.rows.manageCars')}
            sublabel={t('settings.rows.manageCarsHint')}
            onPress={() => router.push('/cars')}
          />
          <SettingsRow
            icon="construct"
            label={t('settings.rows.serviceHistory')}
            sublabel={t('settings.rows.serviceHistoryHint')}
            onPress={() => router.push('/maintenance')}
          />
          <SettingsRow
            icon="notifications"
            label={t('settings.rows.reminderSettings')}
            sublabel={t('settings.rows.reminderSettingsHint')}
            onPress={() => router.push('/maintenance/reminders')}
          />
        </Section>

        <Section title={t('settings.manage')}>
          {canManageUsers ? (
            <SettingsRow
              icon="lock-closed-outline"
              label={t('maintenance.users.title')}
              sublabel={t('maintenance.users.subtitle')}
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
          {/* One row, not two: export and import are two halves of the same
              screen, and two rows with the same label and destination just
              looked like a duplicate. */}
          {canManageSettings ? (
            <>
              <SettingsRow
                icon="cloud-upload-outline"
                label={t('settings.rows.exportData')}
                sublabel={t('settings.rows.exportDataHint')}
                onPress={() => router.push('/backup')}
              />
              <SettingsRow
                icon="analytics-outline"
                label={t('settings.rows.fleetAnalytics')}
                sublabel={t('settings.rows.fleetAnalyticsHint')}
                onPress={() => router.push('/fleet-analytics')}
              />
            </>
          ) : null}
        </Section>

        <Section title={t('settings.about')}>
          <SettingsRow
            icon="information-circle-outline"
            label={t('settings.rows.aboutVehico')}
            sublabel={t('common.appSlogan')}
            onPress={() =>
              Alert.alert(t('common.appName'), t('settings.rows.aboutMessage'))
            }
          />
        </Section>
      </ScrollView>
    </SafeAreaView>
  );
}
