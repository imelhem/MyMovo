import { BrandText as Text } from '@/components/brand-text';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState, type ReactNode } from 'react';
import { Pressable, ScrollView, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { getListItems, LIST_CATEGORIES, type ListCategory } from '@/db/lists';
import { ScreenHeader } from '@/components/screen-header';
import { appVersionLabel } from '@/utils/app-version';

const CATEGORY_ICONS: Record<ListCategory, keyof typeof Ionicons.glyphMap> = {
  fuel_type: 'water',
  gas_station: 'business',
  charging_network: 'flash',
  service_type: 'construct',
  expense_category: 'card',
  income_source: 'cash',
  payment_method: 'wallet',
  place: 'location',
  driver: 'person',
  cargo_type: 'cube',
  unit: 'scale',
  reason: 'document-text',
};

function ManagerRow({
  icon,
  label,
  sublabel,
  onPress,
}: {
  icon: keyof typeof Ionicons.glyphMap;
  label: string;
  sublabel?: string;
  onPress: () => void;
}) {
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

export default function ManageDataScreen() {
  const router = useRouter();
  const db = useSQLiteContext();
  const { t } = useAppTranslation();
  const [counts, setCounts] = useState<Record<ListCategory, number>>({
    fuel_type: 0,
    gas_station: 0,
    charging_network: 0,
    service_type: 0,
    expense_category: 0,
    income_source: 0,
    payment_method: 0,
    place: 0,
    driver: 0,
    cargo_type: 0,
    unit: 0,
    reason: 0,
  });

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const next: Record<ListCategory, number> = {
          fuel_type: 0,
          gas_station: 0,
          charging_network: 0,
          service_type: 0,
          expense_category: 0,
          income_source: 0,
          payment_method: 0,
          place: 0,
          driver: 0,
          cargo_type: 0,
          unit: 0,
          reason: 0,
        };
        for (const { category } of LIST_CATEGORIES) {
          const items = await getListItems(db, category);
          if (active) {
            next[category] = items.length;
          }
        }
        if (active) {
          setCounts(next);
        }
      }
      load();
      return () => {
        active = false;
      };
    }, [db]),
  );

  function open(category: ListCategory) {
    router.push({
      pathname: '/list-editor',
      params: { category },
    });
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="px-4">
        <ScreenHeader
          title={t('maintenance.manageData.title')}
          backTo="/settings"
        />
      </View>

      <ScrollView contentContainerClassName="gap-5 p-4 pb-16">
        <Text className="px-2 font-sans text-sm text-foreground-muted">
          {t('maintenance.manageData.subtitle')}
        </Text>

        <Section title={t('maintenance.manageData.lists')}>
          {LIST_CATEGORIES.map(({ category, label }) => (
            <ManagerRow
              key={category}
              icon={CATEGORY_ICONS[category]}
              label={t(`maintenance.manageData.categories.${category}`, {
                defaultValue: label,
              })}
              sublabel={
                category === 'fuel_type'
                  ? t('maintenance.manageData.fixedFuelTypes')
                  : t('maintenance.manageData.savedCount', {
                      count: counts[category],
                    })
              }
              onPress={() => open(category)}
            />
          ))}
        </Section>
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
