/**
 * Shared step layout for the onboarding feature tour.
 * Each feature gets its own screen with a big icon, title, description,
 * a progress bar, and Back / Next navigation.
 *
 * The tour is never a trap: a Skip action in the header jumps straight to
 * vehicle setup, so the user can bail out of the tour at any step.
 */
import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import { useEffect, useState } from 'react';
import { Animated, Easing, Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { OnboardingSkipButton } from '@/components/onboarding-skip-button';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import '@/lib/nativewind-interop';

type OnboardingFeatureStepProps = {
  step: number;
  total: number;
  icon: keyof typeof Ionicons.glyphMap;
  titleKey: string;
  descriptionKey: string;
  onNext: () => void;
  onBack?: () => void;
  isLast?: boolean;
};

export function OnboardingFeatureStep({
  step,
  total,
  icon,
  titleKey,
  descriptionKey,
  onNext,
  onBack,
  isLast = false,
}: OnboardingFeatureStepProps) {
  const router = useRouter();
  const { t, isRTL } = useAppTranslation();
  const { palette } = useAppTheme();

  // Entrance: icon, title and copy reveal in sequence.
  const [entrance] = useState(() => new Animated.Value(0));
  // The bar starts at the previous step so it visibly fills as the step
  // arrives, instead of snapping to the new value.
  const [progress] = useState(() =>
    new Animated.Value(Math.max(step - 1, 0) / total),
  );

  useEffect(() => {
    Animated.parallel([
      Animated.timing(entrance, {
        toValue: 1,
        duration: 420,
        delay: 60,
        easing: Easing.out(Easing.cubic),
        useNativeDriver: true,
      }),
      Animated.timing(progress, {
        toValue: step / total,
        duration: 520,
        delay: 60,
        easing: Easing.out(Easing.cubic),
        // Width cannot be driven natively.
        useNativeDriver: false,
      }),
    ]).start();
  }, [entrance, progress, step, total]);

  /** Fade + lift for the nth block, offset by a fixed stagger. */
  const reveal = (index: number) => {
    const start = index * 0.16;
    const range = [start, start + 0.62];
    return {
      opacity: entrance.interpolate({
        inputRange: range,
        outputRange: [0, 1],
        extrapolate: 'clamp',
      }),
      transform: [
        {
          translateY: entrance.interpolate({
            inputRange: range,
            outputRange: [16, 0],
            extrapolate: 'clamp',
          }),
        },
      ],
    };
  };

  const handleBack = () => {
    if (onBack) {
      onBack();
    }
  };

  /** Leaves the tour early and continues with vehicle setup. */
  const handleSkip = () => {
    router.replace('/onboarding/vehicle');
  };

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <ScrollView
        contentContainerClassName="flex-1 items-center justify-between gap-6 p-6"
      >
        {/* Header: step counter + back + skip */}
        <View className="relative w-full flex-row items-center px-4">
          {onBack ? (
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('common.back')}
              onPress={handleBack}
              hitSlop={8}
              className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
            >
              <Ionicons
                name={isRTL ? 'chevron-forward' : 'chevron-back'}
                size={20}
                color={palette.foreground}
              />
            </Pressable>
          ) : (
            <View className="h-10 w-10" />
          )}
          <Text className="flex-1 text-center font-sans text-xs text-foreground-muted uppercase tracking-wider">
            {t('onboarding.features.progress', { step, total })}
          </Text>
          <View className="h-10 w-10" />
          {/* Skip sits in the corner, out of the counter's flow, so the step
              label stays optically centred. */}
          <View
            className={`absolute top-0 ${isRTL ? 'left-0' : 'right-0'}`}
          >
            <OnboardingSkipButton
              variant="inline"
              label={t('onboarding.features.skip')}
              accessibilityHint={t('onboarding.features.skipHint')}
              onPress={handleSkip}
            />
          </View>
        </View>

        {/* Progress bar */}
        <View className="w-full px-4">
          <View className="h-1.5 w-full bg-background-elevated rounded-full overflow-hidden">
            <Animated.View
              className="h-full bg-brand rounded-full"
              style={{
                width: progress.interpolate({
                  inputRange: [0, 1],
                  outputRange: ['0%', '100%'],
                }),
              }}
            />
          </View>
        </View>

        {/* Feature content */}
        <View className="flex-1 items-center justify-center gap-6 px-8">
          <Animated.View
            style={reveal(0)}
            className="h-28 w-28 items-center justify-center rounded-[40px] bg-brand/10 border border-brand/20"
          >
            <Ionicons name={icon} size={56} color={palette.brand} />
          </Animated.View>

          <Animated.View style={reveal(1)} className="w-full">
            <Text
              className="text-center font-sans-bold text-3xl text-foreground leading-tight"
              numberOfLines={2}
            >
              {t(titleKey)}
            </Text>
          </Animated.View>

          <Animated.View style={reveal(2)} className="w-full">
            <Text
              className="text-center font-sans text-sm text-foreground-muted leading-7 px-6"
              numberOfLines={4}
            >
              {t(descriptionKey)}
            </Text>
          </Animated.View>
        </View>

        {/* Footer: Next / Finish */}
        <View className="w-full px-4 gap-3">
          {onBack ? (
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('common.back')}
              onPress={handleBack}
              className="w-full items-center rounded-2xl border border-border bg-card py-4 active:opacity-90"
            >
              <Text className="font-sans-semibold text-base text-foreground">
                {t('common.back')}
              </Text>
            </Pressable>
          ) : null}

          <Pressable
            accessibilityRole="button"
            onPress={onNext}
            className="w-full items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {isLast ? t('onboarding.features.finish') : t('common.next')}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}
