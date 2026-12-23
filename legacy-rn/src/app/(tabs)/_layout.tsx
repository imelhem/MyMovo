import { Tabs } from 'expo-router';

import { TabBar } from '@/components/tab-bar';
import { useAppTranslation } from '@/i18n/useAppTranslation';

export default function TabsLayout() {
  const { t } = useAppTranslation();
  return (
    <Tabs
      /**
       * `history` keeps the tab history instead of resetting it.
       *
       * The default (`firstRoute`) throws the history away on every tab
       * switch, so the hardware back button always jumped to the FIRST tab —
       * the home screen — no matter which screen the user had actually come
       * from. Opening "Service history" from Settings and pressing back landed
       * on myMovo instead of Settings.
       *
       * With `history` the tabs behave like a browser: back returns to the
       * screen you were on before, and keeps returning until the first tab.
       */
      backBehavior="history"
      tabBar={() => <TabBar />}
      screenOptions={{ headerShown: false }}
    >
      <Tabs.Screen name="index" options={{ title: t('common.tabs.garage') }} />
      <Tabs.Screen
        name="reports"
        options={{ title: t('common.tabs.reports') }}
      />
      <Tabs.Screen name="settings" options={{ title: t('common.tabs.more') }} />
      <Tabs.Screen
        name="maintenance"
        options={{ title: t('common.tabs.maintenance'), href: null }}
      />
      <Tabs.Screen
        name="logs"
        options={{ title: t('common.tabs.logs'), href: null }}
      />
    </Tabs>
  );
}
