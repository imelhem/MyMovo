/* global jest, it, expect */
import { act, renderHook } from '@testing-library/react-native';
import type {
  ScrollView,
  TextInput,
  NativeSyntheticEvent,
  NativeScrollEvent,
} from 'react-native';
import { useFocusedInputScroll } from '@/hooks/useFocusedInputScroll';

function setup() {
  const hook = renderHook(() => useFocusedInputScroll());
  const scrollTo = jest.fn();
  let viewportHeight = 650;
  let inputTop = 580;
  const input = {
    measureInWindow: (
      callback: (x: number, y: number, w: number, h: number) => void,
    ) => callback(0, inputTop, 300, 48),
  } as TextInput;
  hook.result.current.scrollRef.current = {
    getNativeScrollRef: () => ({
      measureInWindow: (
        callback: (x: number, y: number, w: number, h: number) => void,
      ) => callback(0, 100, 400, viewportHeight),
    }),
    scrollTo,
  } as unknown as ScrollView;
  return {
    ...hook,
    input,
    scrollTo,
    resize: (height: number) => {
      viewportHeight = height;
    },
    moveInput: (y: number) => {
      inputTop = y;
    },
  };
}
it('scrolls the focused notification input above the resized keyboard viewport', () => {
  const hook = setup();
  act(() => hook.result.current.focus(hook.input));
  expect(hook.scrollTo).not.toHaveBeenCalled();
  hook.resize(350);
  act(() => hook.result.current.ensureVisible());
  expect(hook.scrollTo).toHaveBeenCalledWith({ y: 194, animated: true });
});
it('adds the required movement to the existing Settings scroll position', () => {
  const hook = setup();
  act(() =>
    hook.result.current.onScroll({
      nativeEvent: { contentOffset: { y: 420 } },
    } as NativeSyntheticEvent<NativeScrollEvent>),
  );
  hook.resize(350);
  act(() => hook.result.current.focus(hook.input));
  expect(hook.scrollTo).toHaveBeenCalledWith({ y: 614, animated: true });
});
it('keeps an already visible field stationary', () => {
  const hook = setup();
  hook.moveInput(250);
  hook.resize(350);
  act(() => hook.result.current.focus(hook.input));
  expect(hook.scrollTo).not.toHaveBeenCalled();
});
it('does not scroll after focus leaves the field', () => {
  const hook = setup();
  act(() => hook.result.current.focus(hook.input));
  act(() => hook.result.current.blur(hook.input));
  hook.resize(350);
  act(() => hook.result.current.ensureVisible());
  expect(hook.scrollTo).not.toHaveBeenCalled();
});
it('ignores a stale native measurement when the user switches fields', () => {
  const hook = setup();
  let delayed:
    ((x: number, y: number, w: number, h: number) => void) | undefined;
  const oldInput = {
    measureInWindow: (callback: typeof delayed) => {
      delayed = callback;
    },
  } as TextInput;
  hook.resize(350);
  act(() => hook.result.current.focus(oldInput));
  hook.moveInput(250);
  act(() => hook.result.current.focus(hook.input));
  act(() => delayed?.(0, 580, 300, 48));
  expect(hook.scrollTo).not.toHaveBeenCalled();
});
