import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import { useEffect, useMemo, useRef, useState } from 'react';
import {
  Animated,
  Easing,
  Modal,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  View,
  useWindowDimensions,
} from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

import { addRecordRoutes } from '@/lib/add-record-navigation';

import { ThemeScope } from '@/components/theme-scope';
import { useAppTheme } from '@/context/settings';
import { useSession } from '@/context/session';
import { useReducedMotion } from '@/hooks/useReducedMotion';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type AddOption = {
  key: keyof typeof addRecordRoutes;
  icon: keyof typeof Ionicons.glyphMap;
  color: string;
};

const OPTIONS: AddOption[] = [
  {
    key: 'fuel',
    icon: 'flash-outline',
    color: '#00DAF3',
  },
  {
    key: 'expense',
    icon: 'receipt-outline',
    color: '#FFB95F',
  },
  {
    key: 'service',
    icon: 'build-outline',
    color: '#FFB4AB',
  },
  {
    key: 'reminder',
    icon: 'notifications-outline',
    color: '#FFC681',
  },
  {
    key: 'reading',
    icon: 'speedometer-outline',
    color: '#4EDEA3',
  },
  {
    key: 'route',
    icon: 'git-branch-outline',
    color: '#9CF0FF',
  },
  {
    key: 'checklist',
    icon: 'list-outline',
    color: '#4EDEA3',
  },
  {
    key: 'income',
    icon: 'cash-outline',
    color: '#4EDEA3',
  },
];

type Props = { visible: boolean; onClose: () => void };

export function AddRecordSheet({ visible, onClose }: Props) {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { height, width, fontScale } = useWindowDimensions();
  const scrollRef = useRef<ScrollView>(null);
  const [contentWidth, setContentWidth] = useState<number | null>(null);
  const gridWidth = contentWidth ?? Math.min(width, 560) - 36;
  const columns = gridWidth < 300 || fontScale > 1.3 ? 1 : 2;
  const tileWidth = (gridWidth - 12 * (columns - 1)) / columns;
  const { palette, isDark } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
  const { can } = useSession();
  const reducedMotion = useReducedMotion();
  const slide = useMemo(() => new Animated.Value(0), []);
  const mayCreate = can('create');
  const row = 'row' as const;
  const align = isRTL ? ('right' as const) : ('left' as const);
  const tileColor = isDark ? '#0A0E14' : palette.background;

  useEffect(() => {
    if (!visible) return;
    slide.setValue(reducedMotion ? 0 : 36);
    const animation = Animated.timing(slide, {
      toValue: 0,
      duration: reducedMotion ? 0 : 240,
      easing: Easing.out(Easing.cubic),
      useNativeDriver: true,
    });
    animation.start();
    return () => animation.stop();
  }, [visible, reducedMotion, slide]);

  return (
    <Modal
      visible={visible}
      transparent
      statusBarTranslucent
      navigationBarTranslucent
      animationType={reducedMotion ? 'none' : 'fade'}
      onRequestClose={onClose}
      onShow={() => scrollRef.current?.scrollTo({ y: 0, animated: false })}
    >
      <ThemeScope style={styles.overlay}>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.close')}
          onPress={onClose}
          style={StyleSheet.absoluteFill}
        />
        <Animated.View
          cssInterop={false}
          onLayout={({ nativeEvent }) => {
            const next = nativeEvent.layout.width - 36;
            if (next > 0)
              setContentWidth((previous) =>
                previous != null && Math.abs(previous - next) < 0.5
                  ? previous
                  : next,
              );
          }}
          style={[
            styles.sheet,
            {
              height: Math.min(840, height - insets.top - 12),
              maxHeight: height - insets.top - 12,
              paddingBottom: Math.max(insets.bottom, 16),
              backgroundColor: isDark ? '#262A31' : palette.card,
              transform: [{ translateY: slide }],
            },
          ]}
        >
          <View style={[styles.handle, { backgroundColor: palette.border }]} />
          <View style={[styles.header, { flexDirection: row }]}>
            <Ionicons
              name="add-circle-outline"
              size={25}
              color={palette.brand}
            />
            <View style={styles.heading}>
              <Text
                accessibilityRole="header"
                style={[
                  styles.title,
                  { color: palette.foreground, textAlign: align },
                ]}
              >
                {t('common.addRecord.menuTitle')}
              </Text>
              <Text
                style={[
                  styles.subtitle,
                  { color: palette.foregroundMuted, textAlign: align },
                ]}
              >
                {mayCreate
                  ? t('common.addRecord.subtitle')
                  : t('maintenance.users.readOnlyHint')}
              </Text>
            </View>
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('common.addRecord.closeMenu')}
              onPress={onClose}
              style={[
                styles.close,
                { backgroundColor: isDark ? '#1C2026' : palette.background },
              ]}
            >
              <Ionicons
                name="close"
                size={22}
                color={palette.foregroundMuted}
              />
            </Pressable>
          </View>
          <ScrollView
            ref={scrollRef}
            style={styles.scrollViewport}
            showsVerticalScrollIndicator={false}
            contentContainerStyle={styles.scroll}
          >
            <View style={[styles.grid, { flexDirection: row }]}>
              {OPTIONS.map((option) => {
                const color = isDark
                  ? option.color
                  : option.key === 'service'
                    ? palette.danger
                    : option.key === 'expense' || option.key === 'reminder'
                      ? palette.amber
                      : option.key === 'reading' ||
                          option.key === 'checklist' ||
                          option.key === 'income'
                        ? palette.live
                        : palette.brand;
                const label = t(`common.addRecord.menu.${option.key}.label`);
                return (
                  <Pressable
                    key={option.key}
                    accessibilityRole="button"
                    accessibilityState={{ disabled: !mayCreate }}
                    accessibilityLabel={label}
                    disabled={!mayCreate}
                    onPress={() => {
                      onClose();
                      router.push(addRecordRoutes[option.key]);
                    }}
                    android_ripple={{ color: `${color}26` }}
                    style={[
                      styles.tile,
                      {
                        width: tileWidth,
                        backgroundColor: tileColor,
                        borderColor: isDark ? '#151B23' : palette.border,
                        opacity: mayCreate ? 1 : 0.5,
                      },
                    ]}
                  >
                    <View style={[styles.tileTop, { flexDirection: row }]}>
                      <View
                        style={[styles.icon, { backgroundColor: `${color}26` }]}
                      >
                        <Ionicons name={option.icon} size={21} color={color} />
                      </View>
                      <Text style={[styles.category, { color }]}>
                        {t(`common.addRecord.menu.${option.key}.category`)}
                      </Text>
                    </View>
                    <Text
                      style={[
                        styles.label,
                        { color: palette.foreground, textAlign: align },
                      ]}
                    >
                      {label}
                    </Text>
                    <Text
                      style={[
                        styles.description,
                        { color: palette.foregroundMuted, textAlign: align },
                      ]}
                    >
                      {t(`common.addRecord.menu.${option.key}.description`)}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </ScrollView>
          <View style={[styles.footer, { flexDirection: row }]}>
            <View style={[styles.footerNote, { flexDirection: row }]}>
              <View style={[styles.dot, { backgroundColor: palette.live }]} />
              <Text style={[styles.note, { color: palette.foregroundMuted }]}>
                {t('common.addRecord.localNote')}
              </Text>
            </View>
            <Pressable
              accessibilityRole="button"
              onPress={onClose}
              style={styles.dismiss}
            >
              <Text style={[styles.note, { color: palette.foregroundMuted }]}>
                {t('common.addRecord.dismiss')}
              </Text>
            </Pressable>
          </View>
        </Animated.View>
      </ThemeScope>
    </Modal>
  );
}

const styles = StyleSheet.create({
  overlay: {
    flex: 1,
    justifyContent: 'flex-end',
    backgroundColor: 'rgba(0,0,0,0.65)',
  },
  sheet: {
    width: '100%',
    maxWidth: 560,
    alignSelf: 'center',
    borderTopLeftRadius: 28,
    borderTopRightRadius: 28,
    paddingHorizontal: 18,
    paddingTop: 12,
    shadowColor: '#000',
    shadowOpacity: 0.35,
    shadowRadius: 24,
    shadowOffset: { width: 0, height: -8 },
    elevation: 16,
  },
  handle: {
    width: 44,
    height: 4,
    borderRadius: 4,
    alignSelf: 'center',
    marginBottom: 22,
  },
  header: { alignItems: 'center', gap: 10, marginBottom: 20, flexShrink: 0 },
  heading: { flex: 1, gap: 4 },
  title: { fontFamily: 'FiraSans_600SemiBold', fontSize: 22, lineHeight: 28 },
  subtitle: { fontFamily: 'FiraCode_400Regular', fontSize: 11, lineHeight: 17 },
  close: {
    width: 40,
    height: 40,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: 24,
  },
  scroll: { paddingBottom: 4 },
  scrollViewport: { flex: 1 },
  grid: { flexWrap: 'wrap', gap: 12 },
  tile: {
    flexGrow: 0,
    flexShrink: 0,
    borderWidth: 1,
    overflow: 'hidden',
    borderRadius: 15,
    padding: 14,
    gap: 8,
    minHeight: 142,
  },
  tileTop: {
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: 4,
    marginBottom: 1,
  },
  icon: {
    width: 36,
    height: 36,
    borderRadius: 10,
    alignItems: 'center',
    justifyContent: 'center',
  },
  category: {
    fontFamily: 'FiraSans_600SemiBold',
    fontSize: 10,
    letterSpacing: 0.7,
    flexShrink: 1,
    textAlign: 'right',
    textTransform: 'uppercase',
  },
  label: { fontFamily: 'FiraSans_600SemiBold', fontSize: 16, lineHeight: 21 },
  description: {
    fontFamily: 'FiraCode_400Regular',
    fontSize: 11,
    lineHeight: 16,
    letterSpacing: 0.2,
  },
  footer: { alignItems: 'center', gap: 8, paddingTop: 12, flexShrink: 0 },
  footerNote: { flex: 1, alignItems: 'center', gap: 5 },
  dot: { width: 6, height: 6, borderRadius: 3 },
  note: {
    fontFamily: 'FiraCode_400Regular',
    fontSize: 10,
    lineHeight: 15,
    flexShrink: 1,
  },
  dismiss: { minHeight: 44, justifyContent: 'center', paddingHorizontal: 4 },
});
