import Ionicons from '@expo/vector-icons/Ionicons';
import { usePathname, useRouter } from 'expo-router';
import { useState } from 'react';
import { Pressable, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

import { AddRecordSheet } from '@/components/add-record-sheet';
import { useAppTheme } from '@/context/settings';
import { needsManualRowMirror } from '@/i18n/languageService';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type TabSlot = {
  key: string;
  label: string;
  icon: keyof typeof Ionicons.glyphMap;
  route: '/' | '/reports' | '/maintenance/reminders' | '/settings';
  match: (pathname: string) => boolean;
};

function slotDefs(t: (key: string) => string): {
  left: TabSlot[];
  right: TabSlot[];
} {
  return {
    left: [
      {
        key: 'garage',
        label: t('common.tabs.garage'),
        icon: 'car-sport',
        route: '/',
        match: (pathname) => pathname === '/',
      },
      {
        key: 'reports',
        label: t('common.tabs.reports'),
        icon: 'bar-chart',
        route: '/reports',
        match: (pathname) => pathname.startsWith('/reports'),
      },
    ],
    right: [
      {
        key: 'reminders',
        label: t('common.tabs.reminders'),
        icon: 'notifications',
        route: '/maintenance/reminders',
        match: (pathname) => pathname.startsWith('/maintenance'),
      },
      {
        key: 'settings',
        label: t('common.tabs.settings'),
        icon: 'settings',
        route: '/settings',
        match: (pathname) => pathname.startsWith('/settings'),
      },
    ],
  };
}

function TabSlotButton({ slot }: { slot: TabSlot }) {
  const router = useRouter();
  const pathname = usePathname();
  const { palette } = useAppTheme();
  const active = slot.match(pathname);
  const color = active ? palette.brand : palette.foregroundMuted;
  return (
    <Pressable
      accessibilityRole="tab"
      accessibilityState={{ selected: active }}
      accessibilityLabel={slot.label}
      onPress={() => router.push(slot.route)}
      hitSlop={4}
      className="flex-1 items-center justify-center gap-0.5 py-2.5 active:opacity-70"
    >
      <Ionicons name={slot.icon} size={22} color={color} />
      <Text
        className={`text-[10px] ${
          active
            ? 'font-sans-semibold text-brand'
            : 'font-sans text-foreground-muted'
        }`}
      >
        {slot.label}
      </Text>
    </Pressable>
  );
}

export function TabBar() {
  const insets = useSafeAreaInsets();
  const { palette, isDark } = useAppTheme();
  const [addOpen, setAddOpen] = useState(false);
  const { t, isRTL } = useAppTranslation();
  const slots = slotDefs(t);
  // Native RTL only lands after a reload, so mirror the row by hand until then.
  const manualMirror = needsManualRowMirror(isRTL);

  return (
    <View
      style={{ paddingBottom: Math.max(insets.bottom, 8) }}
      className={`items-center border-t border-border bg-card px-2 ${
        manualMirror ? 'flex-row-reverse' : 'flex-row'
      }`}
    >
      {slots.left.map((slot) => (
        <TabSlotButton key={slot.key} slot={slot} />
      ))}

      <Pressable
        accessibilityRole="button"
        accessibilityLabel={t('common.addLog')}
        onPress={() => setAddOpen(true)}
        className="flex-1 items-center justify-center py-1.5 active:opacity-70"
      >
        <View
          style={{
            elevation: 6,
            shadowColor: palette.foreground,
            // A heavy black shadow reads as a dirty halo on the light background.
            shadowOpacity: isDark ? 0.35 : 0.14,
            shadowRadius: isDark ? 10 : 6,
            shadowOffset: { width: 0, height: 4 },
          }}
          className="h-14 w-14 items-center justify-center rounded-full bg-brand"
        >
          <Ionicons name="add" size={30} color={palette.onBrand} />
        </View>
      </Pressable>

      {slots.right.map((slot) => (
        <TabSlotButton key={slot.key} slot={slot} />
      ))}

      <AddRecordSheet visible={addOpen} onClose={() => setAddOpen(false)} />
    </View>
  );
}
