import { BrandText as Text } from '@/components/brand-text';
import Ionicons from '@expo/vector-icons/Ionicons';
import { usePathname, useRouter } from 'expo-router';
import { useState } from 'react';
import { Pressable, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

import { AddRecordSheet } from '@/components/add-record-sheet';
import { useAppTheme } from '@/context/settings';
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
  const { t } = useAppTranslation();
  const slots = slotDefs(t);

  return (
    <View
      style={{
        position: 'absolute',
        bottom: Math.max(insets.bottom, 12),
        left: 12,
        right: 12,
        maxWidth: 560,
        alignSelf: 'center',
        borderRadius: 999,
        backgroundColor: palette.card,
        borderWidth: 1,
        borderColor: palette.border,
        shadowColor: '#000',
        shadowOpacity: 0.3,
        shadowRadius: 16,
        shadowOffset: { width: 0, height: 8 },
        elevation: 8,
      }}
      className="flex-row items-center gap-2 px-2"
    >
      {slots.left.map((slot) => (
        <TabSlotButton key={slot.key} slot={slot} />
      ))}

      <Pressable
        accessibilityRole="button"
        accessibilityLabel={t('common.addLog')}
        onPress={() => setAddOpen(true)}
        className="flex-1 items-center justify-center py-2.5 active:opacity-70"
        hitSlop={8}
      >
        <View
          style={{
            elevation: 6,
            shadowColor: palette.brand,
            // A heavy black shadow reads as a dirty halo on the light background.
            shadowOpacity: isDark ? 0.35 : 0.14,
            shadowRadius: isDark ? 10 : 6,
            shadowOffset: { width: 0, height: 0 },
          }}
          className="-mt-6 h-14 w-14 items-center justify-center rounded-full bg-brand"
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
