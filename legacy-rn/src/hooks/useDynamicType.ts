import { useEffect, useState } from 'react';
import { AppState, PixelRatio, Platform } from 'react-native';

/**
 * Hook to get the user's Dynamic Type size preference.
 * Returns a multiplier (1.0 = default, up to ~2.0 for largest accessibility size).
 *
 * - iOS: `PixelRatio.getFontScale()` tracks the Dynamic Type text size.
 * - Android: `PixelRatio.getFontScale()` tracks the font size setting.
 * - Web: the root font size, so browser zoom / user font-size settings are
 *   picked up.
 *
 * WHY THE PLATFORM CHECK MATTERS
 * ------------------------------
 * The web branch must be selected on `Platform.OS`, never on
 * `typeof window !== 'undefined'`. React Native sets `global.window = global`
 * (react-native/Libraries/Core/setUpGlobals.js), so `window` DOES exist on
 * native — but it has no `matchMedia`, and calling it throws
 * "TypeError: undefined is not a function". Because that throw happens in an
 * effect, React reports it against the component that was rendering, and the
 * release build turns it into a fatal crash of the whole app.
 */
export function useDynamicTypeScale(): number {
  const [scale, setScale] = useState(1);

  useEffect(() => {
    if (Platform.OS === 'web') {
      if (typeof document === 'undefined' || typeof getComputedStyle !== 'function') {
        return;
      }
      const rootFontSize = parseFloat(
        getComputedStyle(document.documentElement).fontSize,
      );
      setScale(Number.isFinite(rootFontSize) && rootFontSize > 0 ? rootFontSize / 16 : 1);
      return;
    }

    // Native: the platform font scale, re-read whenever the app comes back to
    // the foreground (the user may have changed the setting while it was in
    // the background).
    const read = () => {
      const fontScale = PixelRatio.getFontScale();
      setScale(Number.isFinite(fontScale) && fontScale > 0 ? fontScale : 1);
    };
    read();
    const subscription = AppState.addEventListener('change', (state) => {
      if (state === 'active') {
        read();
      }
    });
    return () => subscription.remove();
  }, []);

  return scale;
}

/**
 * Hook to get a scaled font size respecting Dynamic Type.
 * Caps at reasonable maximum to prevent layout breakage.
 */
export function useScaledFontSize(
  baseSize: number,
  options?: { min?: number; max?: number; allowScalingDown?: boolean }
): number {
  const scale = useDynamicTypeScale();
  const { min = 10, max = 32, allowScalingDown = true } = options || {};

  let scaled = baseSize * scale;

  if (!allowScalingDown && scale < 1) {
    scaled = baseSize;
  }

  return Math.min(Math.max(scaled, min), max);
}

/**
 * Get scaled spacing that respects Dynamic Type.
 * Spacing should scale more conservatively than text.
 */
export function useScaledSpacing(baseSpacing: number): number {
  const scale = useDynamicTypeScale();
  // Spacing scales at 50% of text scaling to prevent excessive whitespace
  const spacingScale = 1 + (scale - 1) * 0.5;

  return Math.round(baseSpacing * spacingScale);
}

/**
 * Get font size class name for NativeWind/Tailwind based on Dynamic Type.
 * Returns appropriate text-* class for the current scale.
 */
export function useFontSizeClass(baseClass: string): string {
  const scale = useDynamicTypeScale();

  if (scale >= 1.5) {
    // Large accessibility sizes - bump up one size
    return baseClass.replace(/text-(xs|sm|base|lg|xl|2xl|3xl|4xl)/, (match) => {
      const sizes = ['xs', 'sm', 'base', 'lg', 'xl', '2xl', '3xl', '4xl'];
      const idx = sizes.indexOf(match.replace('text-', ''));
      return idx < sizes.length - 1 ? `text-${sizes[idx + 1]}` : match;
    });
  }

  if (scale <= 0.85) {
    // User prefers smaller text
    return baseClass.replace(/text-(xs|sm|base|lg|xl|2xl|3xl|4xl)/, (match) => {
      const sizes = ['xs', 'sm', 'base', 'lg', 'xl', '2xl', '3xl', '4xl'];
      const idx = sizes.indexOf(match.replace('text-', ''));
      return idx > 0 ? `text-${sizes[idx - 1]}` : match;
    });
  }

  return baseClass;
}
