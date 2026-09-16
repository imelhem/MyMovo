import Ionicons from '@expo/vector-icons/Ionicons';
import { usePathname, useRouter } from 'expo-router';
import { useState } from 'react';
import { Pressable, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

import { AddRecordSheet } from '@/components/add-record-sheet';
import { useAppTheme } from '@/context/settings';

type TabSlot = {
  key: string;
  label: string;
  icon: keyof typeof Ionicons.glyphMap;
  route: '/' | '/reports' | '/maintenance/reminders' | '/settings';
  match: (pathname: string) => boolean;
};

const SLOTS: TabSlot[] = [
  {
    key: 'garage',
    label: 'Garage',
    icon: 'car-sport',
    route: '/',
    match: (pathname) => pathname === '/',
  },
  {
    key: 'reports',
    label: 'Reports',
    icon: 'bar-chart',
    route: '/reports',
    match: (pathname) => pathname.startsWith('/reports'),
  },
  {
    key: 'reminders',
    label: 'Reminders',
    icon: 'notifications',
    route: '/maintenance/reminders',
    match: (pathname) => pathname.startsWith('/maintenance'),
  },
  {
    key: 'settings',
    label: 'Settings',
    icon: 'settings',
    route: '/settings',
    match: (pathname) => pathname.startsWith('/settings'),
  },
];

export function TabBar() {
  const router = useRouter();
  const pathname = usePathname();
  const insets = useSafeAreaInsets();
  const { palette } = useAppTheme();
  const [addOpen, setAddOpen] = useState(false);

  return (
    <View
      style={{ paddingBottom: Math.max(insets.bottom, 8) }}
      className="flex-row items-center border-t border-border bg-card px-2"
    >
      {SLOTS.map((slot) => {
        const active = slot.match(pathname);
        const color = active ? palette.brand : palette.foregroundMuted;
        return (
          <Pressable
            key={slot.key}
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
                active ? 'font-sans-semibold text-brand' : 'font-sans text-foreground-muted'
              }`}
            >
              {slot.label}
            </Text>
          </Pressable>
        );
      })}

      <Pressable
        accessibilityRole="button"
        accessibilityLabel="Add log"
        onPress={() => setAddOpen(true)}
        className="absolute left-1/2 top-0 -ml-7 items-center"
        style={{ marginTop: -24 }}
      >
        <View
          style={{
            elevation: 6,
            shadowColor: '#000',
            shadowOpacity: 0.35,
            shadowRadius: 10,
            shadowOffset: { width: 0, height: 4 },
          }}
          className="h-14 w-14 items-center justify-center rounded-full bg-brand active:opacity-90"
        >
          <Ionicons name="add" size={30} color="#12161A" />
        </View>
      </Pressable>

      <AddRecordSheet visible={addOpen} onClose={() => setAddOpen(false)} />
    </View>
  );
}
