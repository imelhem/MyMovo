/**
 * NativeWind interop for animated views.
 *
 * NativeWind only maps `className` for the core React Native components it
 * registers internally (View, Text, Pressable, ...). `Animated.View` is not
 * one of them, so a `className` on an animated view is silently dropped —
 * the view then renders with the default flexbox styles instead of the
 * design tokens.
 *
 * Registering it once keeps animated views on the same tokens as the rest
 * of the app. The mapping merges the token styles into the `style` prop,
 * so an animated style (`opacity`, `transform`, ...) keeps working.
 */
import { cssInterop } from 'nativewind';
import { Animated } from 'react-native';

cssInterop(Animated.View, { className: 'style' });
