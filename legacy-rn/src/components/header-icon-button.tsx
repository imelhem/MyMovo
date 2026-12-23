import Ionicons from '@expo/vector-icons/Ionicons';
import { Pressable } from 'react-native';

import { useAppTheme } from '@/context/settings';

type HeaderIconButtonProps = {
  /** Glyph to render. */
  icon: keyof typeof Ionicons.glyphMap;
  /**
   * Accessible name. The glyph carries no meaning on its own, so every icon
   * button must name its action.
   */
  accessibilityLabel: string;
  onPress: () => void;
  /** Glyph size in points. */
  size?: number;
  /** Overrides the glyph colour. */
  color?: string;
  /** Marks the button as a toggle that is currently on. */
  selected?: boolean;
};

/**
 * The single round icon button used by every screen header.
 *
 * 44pt across (iOS minimum; comfortably above the 48dp Android guidance and
 * the 24 CSS px WCAG floor on web), so the target never depends on the glyph
 * size.
 */
export function HeaderIconButton({
  icon,
  accessibilityLabel,
  onPress,
  size = 22,
  color,
  selected = false,
}: HeaderIconButtonProps) {
  const { palette } = useAppTheme();
  const tint = color ?? (selected ? palette.brand : palette.foreground);

  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={accessibilityLabel}
      accessibilityState={selected ? { selected: true } : undefined}
      onPress={onPress}
      hitSlop={6}
      className="h-11 w-11 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
    >
      <Ionicons name={icon} size={size} color={tint} />
    </Pressable>
  );
}
