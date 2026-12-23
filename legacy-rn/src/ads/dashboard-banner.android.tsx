import { usePurchases } from '@/purchases/context';
import { useCallback, useState } from 'react';
import { useFocusEffect } from 'expo-router';
import { Text, View, useWindowDimensions } from 'react-native';
import { useAds } from './context';
import { getAdsSdk } from './sdk.android';
import { DASHBOARD_BANNER_ID } from './config';
import { useSession } from '@/context/session';
import { useAppTranslation } from '@/i18n/useAppTranslation';

export function InlineAdBanner({
  unitId = DASHBOARD_BANNER_ID,
}: {
  unitId?: string;
}) {
  const { ready, start } = useAds();
  const { ready: purchasesReady, hasPro } = usePurchases();
  const { locked } = useSession();
  const { t } = useAppTranslation();
  const { width } = useWindowDimensions();
  const [focused, setFocused] = useState(false);
  const [failed, setFailed] = useState(false);
  useFocusEffect(
    useCallback(() => {
      setFocused(true);
      if (!locked && purchasesReady && !hasPro) void start();
      return () => setFocused(false);
    }, [start, locked, purchasesReady, hasPro]),
  );
  if (!purchasesReady || hasPro || !ready || !focused || locked || failed)
    return null;
  const { BannerAd, BannerAdSize, TestIds } = getAdsSdk();
  return (
    <View className="my-6 items-center gap-2" style={{ overflow: 'hidden' }}>
      <Text className="font-sans text-xs text-foreground-muted">
        {t('settings.ads.advertisement')}
      </Text>
      <BannerAd
        key={Math.round(width)}
        unitId={__DEV__ ? TestIds.BANNER : unitId}
        size={BannerAdSize.INLINE_ADAPTIVE_BANNER}
        width={Math.max(1, Math.floor(width - 32))}
        maxHeight={100}
        requestOptions={{ requestNonPersonalizedAdsOnly: true }}
        onAdFailedToLoad={() => setFailed(true)}
      />
    </View>
  );
}

export { InlineAdBanner as DashboardBanner };
