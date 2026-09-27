import { Tabs } from 'expo-router';

import { TabBar } from '@/components/tab-bar';
import { useAppTranslation } from '@/i18n/useAppTranslation';

export default function TabsLayout() {
  const { t } = useAppTranslation();
  return (
    <Tabs
      tabBar={() => <TabBar />}
      screenOptions={{ headerShown: false }}
    >
      <Tabs.Screen name="index" options={{ title: t('common.tabs.garage') }} />
      <Tabs.Screen name="reports" options={{ title: t('common.tabs.reports') }} />
      <Tabs.Screen name="settings" options={{ title: t('common.tabs.more') }} />
      <Tabs.Screen name="maintenance" options={{ title: t('common.tabs.maintenance'), href: null }} />
      <Tabs.Screen name="logs" options={{ title: t('common.tabs.logs'), href: null }} />
    </Tabs>
  );
}
