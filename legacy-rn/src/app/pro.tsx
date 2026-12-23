import { useState } from 'react';
import {
  ActivityIndicator,
  Linking,
  Pressable,
  ScrollView,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { BrandText as Text } from '@/components/brand-text';
import { ScreenHeader } from '@/components/screen-header';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { usePurchases } from '@/purchases/context';
import type { PurchasesPackage } from 'react-native-purchases';

const PRIVACY = 'https://mymovo.mabi3ati.com/privacy.html';
const MANAGE =
  'https://play.google.com/store/account/subscriptions?sku=mymovo_pro&package=mymovo.mypp';
export default function ProScreen() {
  const { t } = useAppTranslation();
  const purchases = usePurchases();
  const [busy, setBusy] = useState(false);
  const [notice, setNotice] = useState('');
  async function run(action: () => Promise<boolean | void>, restoring = false) {
    if (busy) return;
    setBusy(true);
    setNotice('');
    try {
      const active = await action();
      if (restoring)
        setNotice(
          t(active ? 'settings.pro.restored' : 'settings.pro.nothingToRestore'),
        );
    } catch {
      setNotice(t('settings.pro.error'));
    } finally {
      setBusy(false);
    }
  }
  function period(pack: PurchasesPackage) {
    return t(
      `settings.pro.${pack.packageType === 'WEEKLY' ? 'weekly' : pack.packageType === 'MONTHLY' ? 'monthly' : 'annual'}`,
    );
  }
  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="px-4">
        <ScreenHeader title="myMovo Pro" backTo="/settings" />
      </View>
      <ScrollView contentContainerClassName="gap-5 p-4 pb-12">
        <View className="gap-3 rounded-3xl border border-border bg-card p-5">
          <Text className="font-sans-semibold text-2xl text-foreground">
            {t(
              purchases.hasPro ? 'settings.pro.active' : 'settings.pro.upgrade',
            )}
          </Text>
          <Text className="font-sans text-base text-foreground">
            {t('settings.pro.features')}
          </Text>
          <Text className="font-sans text-sm text-foreground-muted">
            {t('settings.pro.freeLimit')}
          </Text>
        </View>
        {!purchases.ready || busy ? (
          <ActivityIndicator accessibilityLabel={t('settings.pro.loading')} />
        ) : null}
        {!purchases.hasPro && purchases.supported
          ? purchases.packages
              .filter((p) =>
                ['WEEKLY', 'MONTHLY', 'ANNUAL'].includes(p.packageType),
              )
              .map((pack) => (
                <Pressable
                  key={pack.identifier}
                  accessibilityRole="button"
                  disabled={busy || !purchases.ready}
                  onPress={() => void run(() => purchases.purchase(pack))}
                  className="gap-1 rounded-2xl border border-border bg-card p-5 disabled:opacity-50"
                >
                  <Text className="font-sans-semibold text-lg text-foreground">
                    {period(pack)}
                  </Text>
                  <Text className="font-sans text-base text-foreground">
                    {pack.product.priceString} / {period(pack)}
                  </Text>
                  <Text className="font-sans-medium text-brand">
                    {t('settings.pro.subscribe')}
                  </Text>
                </Pressable>
              ))
          : null}
        {!purchases.hasPro && purchases.ready && !purchases.packages.length ? (
          <>
            <Text className="font-sans text-foreground-muted">
              {t('settings.pro.unavailable')}
            </Text>
            <Pressable
              accessibilityRole="button"
              disabled={busy}
              onPress={() => void run(purchases.refresh)}
              className="p-4"
            >
              <Text className="font-sans-medium text-brand">
                {t('settings.pro.retry')}
              </Text>
            </Pressable>
          </>
        ) : null}
        {notice ? (
          <Text
            accessibilityLiveRegion="polite"
            className="font-sans text-foreground"
          >
            {notice}
          </Text>
        ) : null}
        <Text className="font-sans text-sm text-foreground-muted">
          {t('settings.pro.renewal')}
        </Text>
        {purchases.supported ? (
          <Pressable
            accessibilityRole="button"
            disabled={busy || !purchases.ready}
            onPress={() => void run(purchases.restore, true)}
            className="rounded-2xl border border-border p-4"
          >
            <Text className="font-sans-medium text-brand">
              {t('settings.pro.restore')}
            </Text>
          </Pressable>
        ) : null}
        <Pressable
          accessibilityRole="link"
          onPress={() => void Linking.openURL(MANAGE)}
          className="p-4"
        >
          <Text className="font-sans-medium text-brand">
            {t('settings.pro.manage')}
          </Text>
        </Pressable>
        <Pressable
          accessibilityRole="link"
          onPress={() => void Linking.openURL(PRIVACY)}
          className="p-4"
        >
          <Text className="font-sans-medium text-brand">
            {t('settings.pro.privacy')}
          </Text>
        </Pressable>
      </ScrollView>
    </SafeAreaView>
  );
}
