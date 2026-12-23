/**
 * Secondary "Skip" action for the onboarding flow.
 *
 * Skip is an escape hatch, never the primary path: it stays visually
 * quieter than the brand CTA (muted text, no filled surface) while still
 * being easy to hit — 44pt tap target, visible press feedback, and an
 * explicit accessibility label so screen readers announce it as an action
 * instead of a stray line of text.
 */
import { useState } from 'react';
import { Animated, Pressable, Text } from 'react-native';

import '@/lib/nativewind-interop';

type OnboardingSkipButtonProps = {
  label: string;
  onPress: () => void;
  /** Announced by screen readers to explain what skipping does. */
  accessibilityHint?: string;
  /**
   * `footer` sits below the primary CTA as a full-width quiet button.
   * `inline` is the compact header variant used by the feature tour.
   */
  variant?: 'footer' | 'inline';
};

export function OnboardingSkipButton({
  label,
  onPress,
  accessibilityHint,
  variant = 'footer',
}: OnboardingSkipButtonProps) {
  // `Animated.Value` in state, not a ref: the lazy initializer runs once and
  // the identity stays stable across renders.
  const [scale] = useState(() => new Animated.Value(1));

  const animateTo = (toValue: number) => {
    Animated.spring(scale, {
      toValue,
      useNativeDriver: true,
      speed: 40,
      bounciness: 4,
    }).start();
  };

  return (
    <Animated.View style={{ transform: [{ scale }] }}>
      <Pressable
        accessibilityRole="button"
        accessibilityLabel={label}
        accessibilityHint={accessibilityHint}
        onPress={onPress}
        onPressIn={() => animateTo(0.94)}
        onPressOut={() => animateTo(1)}
        hitSlop={variant === 'inline' ? 12 : 8}
        className={
          variant === 'inline'
            ? 'h-10 min-w-10 items-center justify-center rounded-full px-3 active:opacity-70'
            : 'h-11 w-full items-center justify-center rounded-2xl active:opacity-70'
        }
      >
        <Text className="font-sans-medium text-sm text-foreground-muted">
          {label}
        </Text>
      </Pressable>
    </Animated.View>
  );
}
