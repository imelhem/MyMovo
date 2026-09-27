import Ionicons from '@expo/vector-icons/Ionicons';
import { type Href, useRouter } from 'expo-router';
import {
  Animated,
  Easing,
  Modal,
  Pressable,
  Text,
  View,
  useWindowDimensions,
} from 'react-native';
import { useEffect, useMemo } from 'react';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

import { ThemeScope } from '@/components/theme-scope';
import { useAppTheme } from '@/context/settings';
import { useSession } from '@/context/session';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type AddOption = {
  key: string;
  labelKey: string;
  icon: keyof typeof Ionicons.glyphMap;
  route?: string;
  comingSoon?: boolean;
  accent?: 'brand' | 'teal';
};

const OPTIONS: AddOption[] = [
  {
    key: 'fuel',
    labelKey: 'common.addRecord.fuel',
    icon: 'water',
    route: '/fuel-log-form',
    accent: 'brand',
  },
  {
    key: 'expense',
    labelKey: 'common.addRecord.expense',
    icon: 'card',
    route: '/expense-form',
    accent: 'brand',
  },
  {
    key: 'service',
    labelKey: 'common.addRecord.service',
    icon: 'build',
    route: '/maintenance-form',
    accent: 'brand',
  },
  {
    key: 'reminder',
    labelKey: 'common.addRecord.reminder',
    icon: 'notifications',
    route: '/reminder-form',
    accent: 'teal',
  },
  {
    key: 'reading',
    labelKey: 'common.addRecord.reading',
    icon: 'speedometer',
    route: '/reading-form',
    accent: 'teal',
  },
  {
    key: 'route',
    labelKey: 'common.addRecord.route',
    icon: 'map',
    route: '/route-form',
    accent: 'teal',
  },
  {
    key: 'checklist',
    labelKey: 'common.addRecord.checklist',
    icon: 'checkbox',
    route: '/checklist-form',
    accent: 'teal',
  },
  {
    key: 'income',
    labelKey: 'common.addRecord.income',
    icon: 'cash',
    route: '/income-form',
    accent: 'teal',
  },
];

type Props = {
  visible: boolean;
  onClose: () => void;
};

function alpha(hex: string, opacity: number): string {
  const value = hex.replace('#', '');
  const r = parseInt(value.slice(0, 2), 16);
  const g = parseInt(value.slice(2, 4), 16);
  const b = parseInt(value.slice(4, 6), 16);
  return `rgba(${r}, ${g}, ${b}, ${opacity})`;
}

export function AddRecordSheet({ visible, onClose }: Props) {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { width } = useWindowDimensions();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const { can } = useSession();
  const slide = useMemo(() => new Animated.Value(0), []);
  const itemAnims = useMemo(() => OPTIONS.map(() => new Animated.Value(0)), []);

  useEffect(() => {
    if (!visible) {
      return;
    }
    slide.setValue(56);
    itemAnims.forEach((anim) => anim.setValue(0));
    Animated.parallel([
      Animated.timing(slide, {
        toValue: 0,
        duration: 280,
        easing: Easing.out(Easing.cubic),
        useNativeDriver: true,
      }),
      Animated.stagger(
        40,
        itemAnims.map((anim) =>
          Animated.timing(anim, {
            toValue: 1,
            duration: 300,
            easing: Easing.out(Easing.cubic),
            useNativeDriver: true,
          }),
        ),
      ),
    ]).start();
  }, [visible, slide, itemAnims]);

  const columns = width >= 400 ? 4 : 3;

  const handleSelect = (route?: string) => {
    if (route == null) {
      return;
    }
    onClose();
    router.push(route as Href);
  };

  const mayCreate = can('create');

  return (
    <Modal
      visible={visible}
      transparent
      statusBarTranslucent
      animationType="fade"
      onRequestClose={onClose}
    >
      <ThemeScope className="flex-1">
        <View className="flex-1 justify-end bg-black/50">
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('common.close')}
            onPress={onClose}
            className="absolute inset-0"
          />
          <Animated.View
            className="max-w-[560px] self-center rounded-t-[20px] border-t px-5 pt-2"
            style={{
              width: '100%',
              paddingBottom: Math.max(insets.bottom, 24),
              backgroundColor: palette.card,
              borderColor: palette.border,
              transform: [{ translateY: slide }],
              shadowColor: '#000',
              shadowOpacity: 0.25,
              shadowRadius: 16,
              shadowOffset: { width: 0, height: -4 },
              elevation: 12,
            }}
          >
            <View
              className="mb-2 mt-1 h-1 w-10 self-center rounded-full"
              style={{ backgroundColor: palette.foregroundMuted, opacity: 0.4 }}
            />

            <View className="mb-4 flex-row items-center">
              <View className="flex-1">
                <Text className="font-sans-semibold text-lg text-foreground">
                  {t('common.addRecord.title')}
                </Text>
                <Text className="mt-0.5 text-xs text-foreground-muted">
                  {mayCreate
                    ? t('common.addRecord.subtitle')
                    : t('maintenance.users.readOnlyHint')}
                </Text>
              </View>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('common.addRecord.closeMenu')}
                onPress={onClose}
                className="h-9 w-9 items-center justify-center rounded-full"
                style={({ pressed }) => [
                  {
                    backgroundColor: palette.backgroundElevated,
                    opacity: pressed ? 0.6 : 1,
                  },
                ]}
              >
                <Ionicons
                  name="close"
                  size={18}
                  color={palette.foregroundMuted}
                />
              </Pressable>
            </View>

            <View className="flex-row flex-wrap justify-center">
              {OPTIONS.map((option, index) => {
                const actionable =
                  mayCreate && !option.comingSoon && option.route != null;
                const label = t(option.labelKey);
                const accent =
                  option.accent === 'teal' ? palette.teal : palette.brand;
                const tinted = alpha(accent, 0.14);
                const anim = itemAnims[index];
                return (
                  <Animated.View
                    key={option.key}
                    style={{
                      width: `${100 / columns}%`,
                      opacity: anim,
                      transform: [
                        {
                          translateY: anim.interpolate({
                            inputRange: [0, 1],
                            outputRange: [16, 0],
                          }),
                        },
                      ],
                    }}
                  >
                    <Pressable
                      accessibilityRole={actionable ? 'button' : undefined}
                      accessibilityState={{ disabled: !actionable }}
                      accessibilityLabel={
                        actionable
                          ? label
                          : t('common.addRecord.comingSoon', { label })
                      }
                      disabled={!actionable}
                      onPress={() => handleSelect(option.route)}
                      className="items-center px-1 py-2.5"
                      style={({ pressed }) => [{ opacity: pressed ? 0.65 : 1 }]}
                    >
                      <View
                        className="mb-2 h-14 w-14 items-center justify-center"
                        style={{
                          borderRadius: 18,
                          backgroundColor: tinted,
                          borderWidth: 1,
                          borderColor: alpha(accent, 0.35),
                          opacity: actionable ? 1 : 0.55,
                        }}
                      >
                        <Ionicons name={option.icon} size={22} color={accent} />
                      </View>
                      <Text
                        className="text-center text-xs text-foreground"
                        numberOfLines={1}
                        adjustsFontSizeToFit
                        minimumFontScale={0.8}
                      >
                        {label}
                      </Text>
                      <Text
                        className="mt-0.5 h-3.5 text-center font-sans-semibold text-[9px] uppercase"
                        style={{
                          color: actionable
                            ? 'transparent'
                            : palette.foregroundMuted,
                          letterSpacing: 0.8,
                        }}
                      >
                        {actionable ? ' ' : t('common.addRecord.soon')}
                      </Text>
                    </Pressable>
                  </Animated.View>
                );
              })}
            </View>
          </Animated.View>
        </View>
      </ThemeScope>
    </Modal>
  );
}
