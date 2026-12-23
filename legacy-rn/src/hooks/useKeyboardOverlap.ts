import { useCallback, useEffect, useRef, useState } from 'react';
import { Keyboard, Platform, View, type KeyboardEvent } from 'react-native';

/** Reserve only actual overlap: Android may already resize a modal's window. */
export function useKeyboardOverlap(enabled: boolean) {
  const viewRef = useRef<View>(null);
  const keyboardTop = useRef<number | null>(null);
  const active = useRef(false);
  const measurement = useRef(0);
  const [overlap, setOverlap] = useState(0);
  const measure = useCallback(() => {
    const request = ++measurement.current;
    const top = keyboardTop.current;
    if (top == null) {
      setOverlap(0);
      return;
    }
    viewRef.current?.measureInWindow((_x, y, _width, height) => {
      if (active.current && request === measurement.current) {
        setOverlap(Math.max(0, Math.min(height, y + height - top)));
      }
    });
  }, []);
  useEffect(() => {
    if (!enabled || Platform.OS === 'web') return;
    active.current = true;
    const update = (event: KeyboardEvent) => {
      keyboardTop.current =
        event.endCoordinates.height > 0 ? event.endCoordinates.screenY : null;
      measure();
    };
    const hide = () => {
      keyboardTop.current = null;
      measure();
    };
    const metrics = Keyboard.metrics();
    keyboardTop.current = metrics?.screenY ?? null;
    measure();
    const subscriptions = [
      Keyboard.addListener('keyboardDidShow', update),
      Keyboard.addListener('keyboardDidHide', hide),
    ];
    if (Platform.OS === 'ios') {
      subscriptions.push(
        Keyboard.addListener('keyboardWillChangeFrame', update),
      );
    }
    return () => {
      active.current = false;
      // Invalidate pending numeric measurement IDs, not a native view ref.
      // eslint-disable-next-line react-hooks/exhaustive-deps
      measurement.current++;
      keyboardTop.current = null;
      subscriptions.forEach((subscription) => subscription.remove());
    };
  }, [enabled, measure]);
  return { viewRef, overlap: enabled ? overlap : 0, onLayout: measure };
}
