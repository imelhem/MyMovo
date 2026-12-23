import type { ReactNode } from 'react';
import { View } from 'react-native';
import { LocaleProvider } from 'expo-router';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { layoutDirectionProps } from '@/i18n/layoutDirection';

/** Update app content and navigation together without remounting screens. */
export function AppDirection({ children }: { children: ReactNode }) {
  const { isRTL, language } = useAppTranslation();
  const { style, ...locale } = layoutDirectionProps(isRTL, language);
  return (
    <LocaleProvider direction={isRTL ? 'rtl' : 'ltr'}>
      <View {...locale} style={[{ flex: 1 }, style]}>
        {children}
      </View>
    </LocaleProvider>
  );
}
