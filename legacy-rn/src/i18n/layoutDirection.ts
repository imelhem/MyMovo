import { Platform, type ViewStyle } from 'react-native';

/** Yoga direction plus RN Web's locale context, updated in both directions. */
export function layoutDirectionProps(isRTL: boolean, language?: string) {
  const direction = isRTL ? 'rtl' : 'ltr';
  return {
    style: { direction } as ViewStyle,
    ...(Platform?.OS === 'web' ? { dir: direction, lang: language } : {}),
  };
}
