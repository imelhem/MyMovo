import { renderHook, waitFor } from '@testing-library/react-native';
import { Component, type ReactNode } from 'react';

/**
 * REGRESSION: the native `window` trap.
 *
 * On a DEVICE, React Native sets `global.window = global`
 * (react-native/Libraries/Core/setUpGlobals.js). So `window` EXISTS — but it is
 * the bare global object, with no `matchMedia`, no `addEventListener` and no
 * `document`.
 *
 * A guard written as `typeof window !== 'undefined'` therefore PASSES on
 * native, and the next line calls a method that does not exist:
 *
 *     window.matchMedia('(prefers-reduced-motion: reduce)')
 *     -> TypeError: undefined is not a function
 *
 * Because the throw happens inside an effect, React attributes it to the
 * component that was rendering, and a release build turns it into a fatal
 * crash of the whole app. That is exactly what shipped in v1.0.4: the app
 * died on launch, on the home tab, and right after adding a car — every
 * screen that renders a `ScreenHeader` calls `useScaledFontSize`.
 *
 * These tests pin the guard to the PLATFORM, not to `window`.
 */

// `Platform` is a native module, unavailable in the jest environment.
// Mock it as native (android) — the platform the bug shipped on.
jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    isTV: false,
    Version: 30,
    isTesting: true,
    select: (spec: Record<string, unknown>) =>
      spec.android ?? spec.native ?? spec.default,
  },
}));

// eslint-disable-next-line @typescript-eslint/no-require-imports
const { Platform } = require('react-native') as typeof import('react-native');
// eslint-disable-next-line @typescript-eslint/no-require-imports
const {
  useDynamicTypeScale,
  useScaledFontSize,
} = require('@/hooks/useDynamicType') as typeof import('@/hooks/useDynamicType');
// eslint-disable-next-line @typescript-eslint/no-require-imports
const { useReducedMotion } = require('@/hooks/useReducedMotion') as typeof import('@/hooks/useReducedMotion');

const ORIGINAL_MATCH_MEDIA = (global as { matchMedia?: unknown }).matchMedia;
const ORIGINAL_ADD_EVENT_LISTENER = (global as { addEventListener?: unknown })
  .addEventListener;

afterEach(() => {
  (global as { matchMedia?: unknown }).matchMedia = ORIGINAL_MATCH_MEDIA;
  (global as { addEventListener?: unknown }).addEventListener =
    ORIGINAL_ADD_EVENT_LISTENER;
});

/** React Native's runtime shape: `window` is the global, with no matchMedia. */
function installNativeLikeWindow() {
  delete (global as { matchMedia?: unknown }).matchMedia;
  delete (global as { addEventListener?: unknown }).addEventListener;
  (global as { window?: unknown }).window = global;
}

/**
 * Captures anything React throws while rendering or running effects. A
 * component-stack error in an effect is exactly how the shipped crash
 * surfaced, and without a boundary React's test renderer swallows it.
 */
class CapturedErrors extends Component<{ children: ReactNode }, { errors: Error[] }> {
  state = { errors: [] as Error[] };

  static getDerivedStateFromError(error: Error) {
    return { errors: [error] };
  }

  componentDidCatch(error: Error) {
    this.setState((prev) => ({ errors: [...prev.errors, error] }));
  }

  render() {
    return this.state.errors.length ? null : this.props.children;
  }
}

function renderCapturing<T>(hook: () => T) {
  const captured: Error[] = [];
  class Spy extends CapturedErrors {
    componentDidCatch(error: Error) {
      captured.push(error);
      super.componentDidCatch(error);
    }
  }
  const view = renderHook(hook, { wrapper: Spy });
  return { view, captured };
}

describe('useDynamicTypeScale on native', () => {
  beforeEach(() => {
    expect(Platform.OS).toBe('android');
    installNativeLikeWindow();
  });

  it('does not touch window.matchMedia', async () => {
    const matchMedia = jest.fn();
    (global as { matchMedia?: unknown }).matchMedia = matchMedia;

    const { view, captured } = renderCapturing(() => useDynamicTypeScale());

    await waitFor(() => expect(view.result.current).toBeGreaterThan(0));
    expect(matchMedia).not.toHaveBeenCalled();
    expect(captured).toEqual([]);
  });

  it('does not throw when window exists but has no matchMedia', async () => {
    const { view, captured } = renderCapturing(() => useDynamicTypeScale());

    await waitFor(() => expect(view.result.current).toBeGreaterThan(0));
    expect(captured).toEqual([]);
  });

  it('returns a usable size on native', async () => {
    const { view, captured } = renderCapturing(() =>
      useScaledFontSize(24, { max: 28 }),
    );
    await waitFor(() => expect(view.result.current).toBeGreaterThan(0));
    expect(view.result.current).toBeLessThanOrEqual(28);
    expect(captured).toEqual([]);
  });
});

describe('useReducedMotion on native', () => {
  beforeEach(() => {
    installNativeLikeWindow();
  });

  it('does not touch window.matchMedia', async () => {
    const matchMedia = jest.fn();
    (global as { matchMedia?: unknown }).matchMedia = matchMedia;

    const { view, captured } = renderCapturing(() => useReducedMotion());

    await waitFor(() => expect(typeof view.result.current).toBe('boolean'));
    expect(matchMedia).not.toHaveBeenCalled();
    expect(captured).toEqual([]);
  });

  it('does not throw when window exists but has no matchMedia', async () => {
    const { view, captured } = renderCapturing(() => useReducedMotion());

    await waitFor(() => expect(typeof view.result.current).toBe('boolean'));
    expect(captured).toEqual([]);
  });
});
