import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import { useEffect, useState } from 'react';
import {
  Animated,
  Easing,
  Pressable,
  ScrollView,
  Text,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { LanguageSelector } from '@/components/language-selector';
import { OnboardingSkipButton } from '@/components/onboarding-skip-button';
import { useAppTheme } from '@/context/settings';
import { useOnboarding } from '@/hooks/useOnboarding';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import '@/lib/nativewind-interop';

export default function OnboardingLanguageScreen() {
  const router = useRouter();
  const { t, isRTL } = useAppTranslation();
  const { palette } = useAppTheme();
  const { markComplete } = useOnboarding();

  // Entrance: header, copy, picker and actions reveal in sequence so the
  // eye lands on the language list before the buttons.
  const [entrance] = useState(() => new Animated.Value(0));

  useEffect(() => {
    Animated.timing(entrance, {
      toValue: 1,
      duration: 420,
      delay: 60,
      easing: Easing.out(Easing.cubic),
      useNativeDriver: true,
    }).start();
  }, [entrance]);

  /** Fade + lift for the nth block, offset by a fixed stagger. */
  const reveal = (index: number) => {
    const start = index * 0.12;
    const range = [start, start + 0.52];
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
            outputRange: [12, 0],
            extrapolate: 'clamp',
          }),
        },
      ],
    };
  };

  const goBack = () => {
    if (router.canGoBack()) {
      router.back();
    } else {
      router.replace('/onboarding/welcome');
    }
  };

  /** Skips the rest of the setup and drops the user into the app. */
  const handleSkip = async () => {
    await markComplete();
    router.replace('/(tabs)');
  };

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <Animated.View
        style={reveal(0)}
        className="flex-row items-center gap-3 px-4 pb-2 pt-4"
      >
        <Text className="flex-1 font-sans-bold text-2xl text-foreground">
          {t('onboarding.language.title')}
        </Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.back')}
          onPress={goBack}
          hitSlop={8}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
        >
          <Ionicons
            name={isRTL ? 'chevron-forward' : 'chevron-back'}
            size={22}
            color={palette.foreground}
          />
        </Pressable>
      </Animated.View>

      <ScrollView contentContainerClassName="gap-4 p-4 pb-16">
        <Animated.View style={reveal(1)}>
          <Text className="px-4 text-center font-sans text-sm text-foreground-muted">
            {t('onboarding.language.subtitle')}
          </Text>
        </Animated.View>

        <Animated.View
          style={reveal(2)}
          className="mx-4 rounded-3xl border border-border bg-card px-3 py-2"
        >
          <LanguageSelector />
        </Animated.View>

        <Animated.View style={reveal(3)} className="mx-4">
          <Pressable
            accessibilityRole="button"
            onPress={() => router.push('/onboarding/features/fuel')}
            className="items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {t('onboarding.language.continue')}
            </Text>
          </Pressable>
        </Animated.View>

        <Animated.View style={reveal(4)}>
          <OnboardingSkipButton
            label={t('onboarding.language.skip')}
            accessibilityHint={t('onboarding.language.skipHint')}
            onPress={() => void handleSkip()}
          />
        </Animated.View>
      </ScrollView>
    </SafeAreaView>
  );
}
