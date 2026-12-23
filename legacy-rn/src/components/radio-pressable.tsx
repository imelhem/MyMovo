import type { KeyboardEvent } from 'react';
import { Platform, Pressable, type PressableProps } from 'react-native';

type Props = Omit<
  PressableProps,
  'onPress' | 'accessibilityRole' | 'accessibilityState'
> & {
  checked: boolean;
  onPress: () => void;
};

/** RN Web does not activate non-button Pressable roles from the keyboard. */
export function RadioPressable({
  checked,
  onPress,
  disabled,
  ...props
}: Props) {
  const webKeys =
    Platform.OS === 'web'
      ? {
          'aria-checked': checked,
          'aria-disabled': !!disabled,
          onKeyDown(event: KeyboardEvent<HTMLElement>) {
            if (disabled) return;
            if (event.key === ' ' || event.key === 'Enter') {
              event.preventDefault();
              if (!event.repeat) onPress();
            } else if (
              [
                'ArrowRight',
                'ArrowDown',
                'ArrowLeft',
                'ArrowUp',
                'Home',
                'End',
              ].includes(event.key)
            ) {
              const group = event.currentTarget.closest('[role="radiogroup"]');
              const items = Array.from(
                group?.querySelectorAll<HTMLElement>(
                  '[role="radio"]:not([aria-disabled="true"])',
                ) ?? [],
              );
              if (!items.length) return;
              event.preventDefault();
              const index = items.indexOf(event.currentTarget);
              const forward =
                event.key === 'ArrowRight' || event.key === 'ArrowDown';
              const next =
                event.key === 'Home'
                  ? 0
                  : event.key === 'End'
                    ? items.length - 1
                    : (index + (forward ? 1 : -1) + items.length) %
                      items.length;
              items[next].focus();
              items[next].click();
            }
          },
        }
      : {};
  return (
    <Pressable
      {...props}
      {...webKeys}
      disabled={disabled}
      accessibilityRole="radio"
      accessibilityState={{ checked, disabled: !!disabled }}
      onPress={onPress}
    />
  );
}
