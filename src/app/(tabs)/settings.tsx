import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import type { ReactNode } from 'react';
import { Alert, Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { useAppTheme } from '@/context/settings';

type RowProps = {
  icon: keyof typeof Ionicons.glyphMap;
  label: string;
  sublabel?: string;
  onPress: () => void;
};

function SettingsRow({ icon, label, sublabel, onPress }: RowProps) {
  const { palette } = useAppTheme();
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
      <Ionicons name="chevron-forward" size={18} color={palette.foregroundMuted} />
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

  function comingSoon(label: string) {
    Alert.alert(label, 'This is not available yet.');
  }

  return (
    <SafeAreaView edges={['top']} className="flex-1 bg-background">
      <View className="px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-2xl text-foreground">More</Text>
      </View>
      <ScrollView contentContainerClassName="gap-5 p-4 pb-16">
        <Section title="General">
          <SettingsRow
            icon="options"
            label="Settings"
            sublabel="Formats, units and reminders"
            onPress={() => router.push('/app-settings')}
          />
        </Section>

        <Section title="Vehicle">
          <SettingsRow
            icon="car-sport"
            label="Manage cars"
            sublabel="Add, edit or remove vehicles"
            onPress={() => router.push('/cars')}
          />
          <SettingsRow
            icon="construct"
            label="Service history"
            sublabel="Maintenance records"
            onPress={() => router.push('/maintenance')}
          />
          <SettingsRow
            icon="notifications"
            label="Reminder settings"
            sublabel="Intervals and notifications"
            onPress={() => router.push('/maintenance/reminders')}
          />
        </Section>

        <Section title="Preferences">
          <SettingsRow
            icon="swap-horizontal"
            label="Currency & units"
            sublabel="See theme, units and formats in Settings"
            onPress={() => router.push('/app-settings')}
          />
        </Section>

        <Section title="Manage">
          <SettingsRow
            icon="library-outline"
            label="Fuel types, stations & more"
            sublabel="Manage lists used when logging"
            onPress={() => router.push('/manage-data')}
          />
        </Section>

        <Section title="Data">
          <SettingsRow
            icon="download-outline"
            label="Export data"
            sublabel="CSV of logs, expenses and services"
            onPress={() => comingSoon('Export data')}
          />
        </Section>

        <Section title="About">
          <SettingsRow
            icon="information-circle-outline"
            label="About Vehico"
            sublabel="Version 1.0.0"
            onPress={() =>
              Alert.alert('Vehico', 'Track fuel, expenses and maintenance for your cars.')
            }
          />
        </Section>
      </ScrollView>
    </SafeAreaView>
  );
}