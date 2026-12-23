/* global jest, beforeEach, it, expect */
import { act, renderHook } from '@testing-library/react-native';
import {
  Keyboard,
  Platform,
  type KeyboardEvent,
  type View,
} from 'react-native';
import { useKeyboardOverlap } from '@/hooks/useKeyboardOverlap';

jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    isTV: false,
    Version: 35,
    select: (s: Record<string, unknown>) => s.android ?? s.default,
  },
}));
let listeners: Record<string, (event: KeyboardEvent) => void>;
let removals: jest.Mock[];
beforeEach(() => {
  listeners = {};
  removals = [];
  jest.spyOn(Keyboard, 'metrics').mockReturnValue(undefined);
  jest.spyOn(Keyboard, 'addListener').mockImplementation((name, handler) => {
    listeners[name] = handler;
    const remove = jest.fn();
    removals.push(remove);
    return { remove } as unknown as ReturnType<typeof Keyboard.addListener>;
  });
});
function show(screenY: number, height = 320) {
  act(() =>
    listeners.keyboardDidShow({
      endCoordinates: { screenY, height },
    } as KeyboardEvent),
  );
}
function setup() {
  const hook = renderHook<
    ReturnType<typeof useKeyboardOverlap>,
    { enabled: boolean }
  >(({ enabled }) => useKeyboardOverlap(enabled), {
    initialProps: { enabled: true },
  });
  let bottom = 853;
  hook.result.current.viewRef.current = {
    measureInWindow: (
      callback: (x: number, y: number, w: number, h: number) => void,
    ) => callback(0, 0, 468, bottom),
  } as View;
  return {
    ...hook,
    resize: (height: number) => {
      bottom = height;
      act(() => hook.result.current.onLayout());
    },
  };
}
it('lifts a non-resizing modal above the keyboard, then restores it on hide', () => {
  const hook = setup();
  show(533);
  expect(hook.result.current.overlap).toBe(320);
  act(() => listeners.keyboardDidHide({} as KeyboardEvent));
  expect(hook.result.current.overlap).toBe(0);
});
it('does not double-shrink an Android window already resized by the OS', () => {
  const hook = setup();
  hook.resize(533);
  show(533);
  expect(hook.result.current.overlap).toBe(0);
});
it('recalculates after the keyboard event arrives before the Android resize', () => {
  const hook = setup();
  show(533);
  expect(hook.result.current.overlap).toBe(320);
  hook.resize(533);
  expect(hook.result.current.overlap).toBe(0);
});
it('responds to changing keyboard heights while editing', () => {
  const hook = setup();
  show(533);
  show(453, 400);
  expect(hook.result.current.overlap).toBe(400);
});
it('ignores delayed measurements after keyboard dismissal', () => {
  const hook = setup();
  let delayed:
    ((x: number, y: number, w: number, h: number) => void) | undefined;
  hook.result.current.viewRef.current = {
    measureInWindow: (callback: typeof delayed) => {
      delayed = callback;
    },
  } as View;
  show(533);
  act(() => listeners.keyboardDidHide({} as KeyboardEvent));
  act(() => delayed?.(0, 0, 468, 853));
  expect(hook.result.current.overlap).toBe(0);
});
it('removes listeners when the sheet closes', () => {
  const hook = setup();
  show(533);
  hook.rerender({ enabled: false });
  expect(hook.result.current.overlap).toBe(0);
  expect(removals.every((remove) => remove.mock.calls.length === 1)).toBe(true);
});
it('handles iOS keyboard frame changes', () => {
  jest.replaceProperty(Platform, 'OS', 'ios');
  const hook = setup();
  act(() =>
    listeners.keyboardWillChangeFrame({
      endCoordinates: { screenY: 553, height: 300 },
    } as KeyboardEvent),
  );
  expect(hook.result.current.overlap).toBe(300);
});
