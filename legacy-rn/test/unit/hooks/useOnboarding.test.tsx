import { act, renderHook, waitFor } from '@testing-library/react-native';
import AsyncStorage from '@react-native-async-storage/async-storage';

import { useOnboarding } from '@/hooks/useOnboarding';

/**
 * REGRESSION: the onboarding flag has to be visible to every consumer.
 *
 * The root gate (`src/app/_layout.tsx`) and the onboarding screens mount
 * `useOnboarding()` separately. When each instance kept a private copy of
 * the flag, completing or SKIPPING onboarding on a screen left the gate
 * with a stale "not completed" value, and the gate immediately bounced the
 * user back to `/onboarding/welcome` — the app could never be reached
 * from the first-run flow.
 *
 * These tests pin the flag to a single shared snapshot.
 */

const STORAGE_KEY = 'vehico_onboarding_completed';

describe('useOnboarding', () => {
  beforeEach(async () => {
    await AsyncStorage.clear();
    const { result, unmount } = renderHook(() => useOnboarding());
    await act(async () => {
      await result.current.reset();
    });
    unmount();
  });

  it('re-reads the persisted flag on refresh', async () => {
    const { result } = renderHook(() => useOnboarding());
    await waitFor(() => expect(result.current.completed).toBe(false));

    await AsyncStorage.setItem(STORAGE_KEY, '1');
    await act(async () => {
      await result.current.refresh();
    });

    expect(result.current.completed).toBe(true);
  });

  it('shares completion between separate hook instances', async () => {
    const gate = renderHook(() => useOnboarding());
    const screen = renderHook(() => useOnboarding());
    await waitFor(() => expect(gate.result.current.completed).toBe(false));

    // The screen skips onboarding.
    await act(async () => {
      await screen.result.current.markComplete();
    });

    // The gate must see it immediately — otherwise it redirects the user
    // back into the onboarding flow.
    await waitFor(() => expect(gate.result.current.completed).toBe(true));
    expect(screen.result.current.completed).toBe(true);
  });

  it('shares reset between separate hook instances', async () => {
    const first = renderHook(() => useOnboarding());
    const second = renderHook(() => useOnboarding());
    await waitFor(() => expect(first.result.current.completed).toBe(false));

    await act(async () => {
      await first.result.current.markComplete();
    });
    await waitFor(() => expect(second.result.current.completed).toBe(true));

    await act(async () => {
      await second.result.current.reset();
    });
    await waitFor(() => expect(first.result.current.completed).toBe(false));
  });
});
