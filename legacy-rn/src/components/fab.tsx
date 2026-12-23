import Ionicons from '@expo/vector-icons/Ionicons';
import { Pressable } from 'react-native';

import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type FabProps = {
  onPress: () => void;
  icon?: keyof typeof Ionicons.glyphMap;
};

export function Fab({ onPress, icon = 'add' }: FabProps) {
  const { palette, isDark } = useAppTheme();
  const { isRTL } = useAppTranslation();
  return (
    <Pressable
      accessibilityRole="button"
      onPress={onPress}
      style={{
        elevation: 6,
        shadowColor: palette.foreground,
        // A heavy black shadow reads as a dirty halo on the light background.
        shadowOpacity: isDark ? 0.35 : 0.14,
        shadowRadius: isDark ? 10 : 6,
        shadowOffset: { width: 0, height: 4 },
      }}
      className={`absolute bottom-8 h-14 w-14 items-center justify-center rounded-full bg-brand active:opacity-90 ${
        isRTL ? 'left-6' : 'right-6'
      }`}
    >
      <Ionicons name={icon} size={28} color={palette.onBrand} />
    </Pressable>
  );
}
