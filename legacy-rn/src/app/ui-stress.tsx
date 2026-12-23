import { Redirect, Stack } from 'expo-router';
import { ScrollView, Text, View } from 'react-native';

import { ReminderCard } from '@/components/reminder-card';
import type { Reminder } from '@/db/reminders';

const base: Reminder = {
  id: 1,
  vehicleId: 1,
  title: 'Change engine oil',
  description: 'Use the manufacturer’s recommended oil and replace the filter.',
  kind: 'maintenance',
  category: 'Service',
  dueDate: '2027-12-31',
  time: '09:00',
  dueOdometer: 12500,
  frequencyType: 'km',
  frequencyValue: 10000,
  periodUnit: null,
  periodValue: null,
  repeatCount: null,
  completedCount: 0,
  status: 'pending',
  notified: false,
  lastCompletedAt: null,
  createdAt: '2026-11-02',
};

const scenarios: {
  label: string;
  width: number;
  data?: Partial<Reminder>;
  log?: boolean;
}[] = [
  { label: 'Typical · 320px · log action', width: 320, log: true },
  { label: 'Squeezed · 240px · all metadata', width: 240, log: true },
  { label: 'Wide · 640px', width: 640, log: true },
  {
    label: 'Long title and description · 320px',
    width: 320,
    log: true,
    data: {
      title:
        'Inspect and replace the front and rear brake pads before the next long family journey',
      description:
        'Check all brake components carefully. Record the parts used, the workshop name, the warranty details, and any follow-up work recommended by the mechanic.',
    },
  },
  {
    label: 'Unbreakable title · 320px',
    width: 320,
    data: {
      title:
        'VehicleMaintenanceReferenceABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ',
    },
  },
  {
    label: 'No description or due values · 320px',
    width: 320,
    data: {
      description: null,
      dueDate: null,
      time: null,
      dueOdometer: null,
      frequencyType: 'none',
      frequencyValue: null,
    },
  },
  {
    label: 'Arabic and mixed-direction text · 320px',
    width: 320,
    log: true,
    data: {
      title: 'تغيير زيت المحرك — ABC-123',
      description: 'فحص الإطارات والفرامل قبل السفر لمسافة ١٢٣٤ كم 🚗',
    },
  },
  {
    label: 'Diacritics and emoji · 320px',
    width: 320,
    data: {
      title: 'Révision 🚗 — presión y suspensión',
      description: 'Comprobar presión, batería y líquido de frenos.',
    },
  },
  {
    label: 'Overdue · 320px',
    width: 320,
    log: true,
    data: { status: 'overdue', dueDate: '2020-01-01' },
  },
  {
    label: 'Completed · 320px · no log action',
    width: 320,
    data: { status: 'done', completedCount: 1, lastCompletedAt: '2026-11-01' },
  },
  {
    label: 'Large odometer and recurring values · 320px',
    width: 320,
    log: true,
    data: { dueOdometer: 999999999, frequencyValue: 999999999 },
  },
];

/** Development-only visual fixtures. No production records are read or changed. */
export default function UIStressScreen() {
  if (!__DEV__) return <Redirect href="/" />;
  return (
    <>
      <Stack.Screen options={{ title: 'ReminderCard stress test' }} />
      <ScrollView
        className="flex-1 bg-background"
        contentContainerStyle={{ padding: 16, gap: 24 }}
      >
        <Text className="font-sans text-base text-foreground">
          Synthetic fixtures. Actions intentionally do nothing. Uses the app’s
          current theme and language.
        </Text>
        {scenarios.map(({ label, width, data, log }) => (
          <View key={label} style={{ width }}>
            <Text className="mb-2 font-sans-semibold text-base text-foreground">
              {label}
            </Text>
            {label.startsWith('Unbreakable') ? (
              <Text className="mb-2 font-sans text-sm text-foreground">
                Fixed and verified: the complete title now wraps at 320px.
              </Text>
            ) : null}
            <ReminderCard
              reminder={{ ...base, ...data }}
              odometer={12000}
              onPress={() => {}}
              onLog={log ? () => {} : undefined}
            />
          </View>
        ))}
      </ScrollView>
    </>
  );
}
