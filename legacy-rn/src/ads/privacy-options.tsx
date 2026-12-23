import { useState } from 'react';
import { Pressable, Text } from 'react-native';
import { useAds } from './context';
import { useAppTranslation } from '@/i18n/useAppTranslation';

export function AdPrivacyOptions() {
  const { privacyOptionsRequired, showPrivacyOptions } = useAds();
  const [busy, setBusy] = useState(false);
  const { t } = useAppTranslation();
  if (!privacyOptionsRequired) return null;
  return (
    <Pressable
      accessibilityRole="button"
      disabled={busy}
      accessibilityState={{ disabled: busy }}
      className="rounded-2xl border border-border bg-card p-4 active:opacity-70"
      onPress={async () => {
        setBusy(true);
        try {
          await showPrivacyOptions();
        } finally {
          setBusy(false);
        }
      }}
    >
      <Text className="font-sans-medium text-brand">
        {t('settings.ads.privacyOptions')}
      </Text>
    </Pressable>
  );
}
