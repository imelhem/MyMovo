import { BrandText as Text } from '@/components/brand-text';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useState } from 'react';
import { Animated, Pressable, ScrollView, View } from 'react-native';
import { Image } from 'expo-image';
import { SafeAreaView } from 'react-native-safe-area-context';

import { useAppTheme } from '@/context/settings';
import { useOnboarding } from '@/hooks/useOnboarding';
import { getVehicles } from '@/db/vehicles';
import { useAppTranslation } from '@/i18n/useAppTranslation';

const APP_LOGO = require('../../../assets/images/mymovo-icon.png');

export default function OnboardingWelcomeScreen() {
  const router = useRouter();
  const db = useSQLiteContext();
  const { t } = useAppTranslation();
  const { palette } = useAppTheme();
  const { markComplete } = useOnboarding();

  const [vehicleCount, setVehicleCount] = useState<number | null>(null);

  const [entrance] = useState(() => new Animated.Value(0));

  useEffect(() => {
    Animated.timing(entrance, {
      toValue: 1,
      duration: 600,
      useNativeDriver: true,
    }).start();
  }, [entrance]);

  useEffect(() => {
    let active = true;
    getVehicles(db)
      .then((vehicles) => {
        if (active) {
          setVehicleCount(vehicles.length);
        }
      })
      .catch(() => {
        if (active) {
          setVehicleCount(0);
        }
      });
    return () => {
      active = false;
    };
  }, [db]);

  // While the DB is still loading, render nothing to avoid a flash.
  if (vehicleCount === null) {
    return null;
  }

  const hasVehicles = vehicleCount > 0;

  const reveal = (index: number) => ({
    opacity: entrance.interpolate({
      inputRange: [0, 0.4 + index * 0.12, 1],
      outputRange: [0, 0, 1],
      extrapolate: 'clamp',
    }),
    transform: [
      {
        translateY: entrance.interpolate({
          inputRange: [0, 0.4 + index * 0.12, 1],
          outputRange: [16, 16, 0],
          extrapolate: 'clamp',
        }),
      },
    ],
  });

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <ScrollView contentContainerClassName="flex-1 items-center justify-center gap-8 p-8">
        {/* App logo — 100x100 */}
        <Animated.View style={reveal(0)}>
          <Image
            source={APP_LOGO}
            className="h-[100px] w-[100px] self-center rounded-[52px]"
            contentFit="contain"
            transition={200}
          />
        </Animated.View>

        <Animated.View style={reveal(1)} className="items-center gap-4 px-4">
          <Text
            className="text-center font-sans-bold text-3xl leading-tight text-foreground"
            style={{ flexWrap: 'wrap' }}
          >
            {t('onboarding.welcome.title')}
          </Text>
          <Text
            className="text-center font-sans text-base leading-8 text-foreground-muted"
            style={{ flexWrap: 'wrap' }}
          >
            {hasVehicles
              ? t('onboarding.welcome.returningBody', { count: vehicleCount })
              : t('onboarding.welcome.intro')}
          </Text>
        </Animated.View>

        {hasVehicles ? (
          <>
            {/* Privacy reminder for returning flow */}
            <Animated.View style={reveal(2)} className="w-full gap-4 px-8">
              <View className="flex-row items-start gap-4 rounded-2xl border border-border bg-card px-4 py-3">
                <View className="mt-0.5 h-6 w-6 flex-shrink-0 rounded-full bg-brand/10">
                  <Ionicons
                    name="lock-closed"
                    size={16}
                    color={palette.brand}
                  />
                </View>
                <Text
                  className="flex-1 font-sans text-sm leading-6 text-foreground"
                  style={{ flexWrap: 'wrap' }}
                >
                  {t('onboarding.welcome.privacyBody')}
                </Text>
              </View>
            </Animated.View>
          </>
        ) : (
          <>
            {/* Privacy pillars (first time only) */}
            <Animated.View style={reveal(2)} className="w-full gap-4 px-8">
              <View className="flex-row items-start gap-4 rounded-2xl border border-border bg-card px-4 py-3">
                <View className="mt-0.5 h-6 w-6 flex-shrink-0 rounded-full bg-brand/10">
                  <Ionicons
                    name="lock-closed"
                    size={16}
                    color={palette.brand}
                  />
                </View>
                <Text
                  className="flex-1 font-sans text-sm leading-6 text-foreground"
                  style={{ flexWrap: 'wrap' }}
                >
                  {t('onboarding.welcome.privacyBody')}
                </Text>
              </View>

              <View className="flex-row items-start gap-4 rounded-2xl border border-border bg-card px-4 py-3">
                <View className="mt-0.5 h-6 w-6 flex-shrink-0 rounded-full bg-background-elevated">
                  <Ionicons
                    name="cloud-offline-outline"
                    size={16}
                    color={palette.foregroundMuted}
                  />
                </View>
                <Text
                  className="flex-1 font-sans text-sm leading-6 text-foreground"
                  style={{ flexWrap: 'wrap' }}
                >
                  {t('onboarding.welcome.noUploads')}
                </Text>
              </View>
            </Animated.View>
          </>
        )}

        <Animated.View style={reveal(3)} className="w-full gap-3 px-8">
          <Pressable
            accessibilityRole="button"
            onPress={() =>
              hasVehicles
                ? (() => {
                    void markComplete();
                    router.replace('/(tabs)');
                  })()
                : router.push('/onboarding/language')
            }
            className="w-full items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {hasVehicles
                ? t('onboarding.welcome.finishAndEnterApp')
                : t('onboarding.welcome.continue')}
            </Text>
          </Pressable>
        </Animated.View>
      </ScrollView>
    </SafeAreaView>
  );
}
