import { useCallback, useRef } from 'react';
import {
  ScrollView,
  TextInput,
  type NativeScrollEvent,
  type NativeSyntheticEvent,
} from 'react-native';

/** Scroll the focused field into the actual visible viewport after keyboard resize. */
export function useFocusedInputScroll() {
  const scrollRef = useRef<ScrollView>(null);
  const focused = useRef<TextInput | null>(null);
  const offset = useRef(0);
  const ensureVisible = useCallback(() => {
    const input = focused.current;
    const scroll = scrollRef.current;
    if (!input || !scroll) return;
    scroll.getNativeScrollRef()?.measureInWindow((_x, top, _width, height) => {
      input.measureInWindow((_inputX, inputTop, _inputWidth, inputHeight) => {
        if (focused.current !== input || scrollRef.current !== scroll) return;
        const bottomGap = inputTop + inputHeight + 16 - (top + height);
        const topGap = inputTop - 16 - top;
        const delta = bottomGap > 0 ? bottomGap : topGap < 0 ? topGap : 0;
        if (delta !== 0)
          scroll.scrollTo({
            y: Math.max(0, offset.current + delta),
            animated: true,
          });
      });
    });
  }, []);
  const focus = useCallback(
    (input: TextInput | null) => {
      focused.current = input;
      ensureVisible();
    },
    [ensureVisible],
  );
  const blur = useCallback((input: TextInput | null) => {
    if (focused.current === input) focused.current = null;
  }, []);
  const onScroll = useCallback(
    (event: NativeSyntheticEvent<NativeScrollEvent>) => {
      offset.current = event.nativeEvent.contentOffset.y;
    },
    [],
  );
  return { scrollRef, ensureVisible, focus, blur, onScroll };
}
