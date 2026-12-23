import type { ReactNode } from 'react';
import type { StyleProp, ViewStyle } from 'react-native';
import { View } from 'react-native';
import { vars } from 'nativewind';

import { useAppTheme } from '@/context/settings';
import { themeVars } from '@/lib/theme';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { layoutDirectionProps } from '@/i18n/layoutDirection';

type ThemeScopeProps = {
  children: ReactNode;
  className?: string;
  style?: StyleProp<ViewStyle>;
};

/**
 * Re-applies the theme colour variables to a subtree.
 *
 * `SettingsProvider` sets them on its own view, but a React Native `Modal`
 * renders outside that view (a portal on web, a separate native view
 * hierarchy on iOS/Android), so its content falls back to the dark defaults
 * declared in `global.css`. Wrap modal content in this so both schemes resolve
 * there. `publishDocumentThemeVars()` covers the same case on web.
 */
export function ThemeScope({ children, className, style }: ThemeScopeProps) {
  const { scheme } = useAppTheme();
  const { isRTL, language } = useAppTranslation();
  const { style: directionStyle, ...locale } = layoutDirectionProps(
    isRTL,
    language,
  );
  return (
    <View
      {...locale}
      className={className}
      style={[vars(themeVars(scheme)), style, directionStyle]}
    >
      {children}
    </View>
  );
}
