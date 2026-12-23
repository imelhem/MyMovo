import { useEffect, useState } from 'react';
import { AccessibilityInfo, Platform } from 'react-native';

/**
 * Hook to detect and respond to reduced motion accessibility preference.
 * Returns true when the user has requested reduced motion.
 *
 * Native uses the real accessibility setting (`AccessibilityInfo`), so
 * "Remove animations" in the OS settings is honoured. The web branch is
 * selected on `Platform.OS`, NOT on `typeof window`: React Native sets
 * `global.window = global`, so `window` exists on native too, but it has no
 * `matchMedia` — calling it throws "undefined is not a function" and takes the
 * app down.
 */
export function useReducedMotion(): boolean {
  const [reduceMotion, setReduceMotion] = useState(false);

  useEffect(() => {
    if (Platform.OS === 'web') {
      if (typeof window === 'undefined' || typeof window.matchMedia !== 'function') {
        return;
      }
      const mediaQuery = window.matchMedia('(prefers-reduced-motion: reduce)');
      setReduceMotion(mediaQuery.matches);

      const handler = (event: MediaQueryListEvent) => {
        setReduceMotion(event.matches);
      };

      mediaQuery.addEventListener('change', handler);
      return () => mediaQuery.removeEventListener('change', handler);
    }

    // Native: the real OS accessibility setting, live.
    AccessibilityInfo.isReduceMotionEnabled()
      .then((enabled) => setReduceMotion(enabled))
      .catch(() => {
        // Not available on this platform; the default (animations on) stands.
      });
    const subscription = AccessibilityInfo.addEventListener(
      'reduceMotionChanged',
      setReduceMotion,
    );
    return () => subscription.remove();
  }, []);

  return reduceMotion;
}

/**
 * Hook to get animation duration respecting reduced motion preference.
 * Returns 0 when reduced motion is enabled, otherwise returns the normal duration.
 */
export function useAnimationDuration(normalDuration: number): number {
  const reduceMotion = useReducedMotion();
  return reduceMotion ? 0 : normalDuration;
}

/**
 * Hook to get spring config respecting reduced motion.
 * Returns a config with no bounce when reduced motion is enabled.
 */
export function useSpringConfig(config: { damping: number; stiffness: number; mass?: number }): { damping: number; stiffness: number; mass?: number } {
  const reduceMotion = useReducedMotion();
  if (reduceMotion) {
    return { damping: 100, stiffness: 1000, mass: config.mass };
  }
  return config;
}
