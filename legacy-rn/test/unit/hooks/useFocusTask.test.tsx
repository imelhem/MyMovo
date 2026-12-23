import { beforeEach, afterEach, expect, it, jest } from '@jest/globals';
import {
  act,
  renderHook,
  waitFor,
  cleanup,
} from '@testing-library/react-native';
import { useCallback, useState } from 'react';
import { useFocusTask, SCREEN_LOAD_TIMEOUT_MS } from '@/hooks/useFocusTask';
jest.mock('expo-router', () => ({
  useFocusEffect: (callback: () => void | (() => void)) => {
    jest
      .requireActual<typeof import('react')>('react')
      .useEffect(callback, [callback]);
  },
}));
const load = jest.fn<(id: number) => Promise<string>>();
function useHarness({ id }: { id: number }) {
  const [value, setValue] = useState('');
  const task = useCallback(
    async (current: () => boolean) => {
      const next = await load(id);
      if (current()) setValue(next);
    },
    [id],
  );
  return { ...useFocusTask(task), value };
}
function deferred() {
  let resolve!: (value: string) => void;
  const promise = new Promise<string>((r) => {
    resolve = r;
  });
  return { promise, resolve };
}
beforeEach(() => {
  load.mockReset();
  jest.spyOn(console, 'error').mockImplementation(() => {});
});
afterEach(() => {
  cleanup();
  jest.restoreAllMocks();
});
it('clears loading on failure and successfully retries', async () => {
  load
    .mockRejectedValueOnce(new Error('database locked'))
    .mockResolvedValueOnce('recovered');
  const hook = renderHook(useHarness, { initialProps: { id: 1 } });
  await waitFor(() => expect(hook.result.current.failed).toBe(true));
  expect(hook.result.current.loading).toBe(false);
  await act(async () => {
    await hook.result.current.refresh();
  });
  expect(hook.result.current.value).toBe('recovered');
  expect(hook.result.current.failed).toBe(false);
});
it('does not let an older vehicle overwrite a newer selection', async () => {
  const old = deferred();
  const fresh = deferred();
  load.mockReturnValueOnce(old.promise).mockReturnValueOnce(fresh.promise);
  const hook = renderHook(useHarness, { initialProps: { id: 1 } });
  hook.rerender({ id: 2 });
  expect(hook.result.current.loading).toBe(true);
  await act(async () => {
    fresh.resolve('vehicle B');
  });
  expect(hook.result.current.value).toBe('vehicle B');
  await act(async () => {
    old.resolve('vehicle A');
  });
  expect(hook.result.current.value).toBe('vehicle B');
  expect(hook.result.current.loading).toBe(false);
});
it('ignores an obsolete failure after a successful retry', async () => {
  let fail!: (error: Error) => void;
  load
    .mockReturnValueOnce(
      new Promise((_resolve, reject) => {
        fail = reject;
      }),
    )
    .mockResolvedValueOnce('latest');
  const hook = renderHook(useHarness, { initialProps: { id: 1 } });
  await act(async () => {
    await hook.result.current.refresh();
  });
  await act(async () => {
    fail(new Error('obsolete request'));
  });
  expect(hook.result.current.value).toBe('latest');
  expect(hook.result.current.failed).toBe(false);
});
it('invalidates work when the screen loses focus or unmounts', async () => {
  const pending = deferred();
  load.mockReturnValueOnce(pending.promise);
  const commit = jest.fn();
  const task = async (current: () => boolean) => {
    await pending.promise;
    if (current()) commit();
  };
  const hook = renderHook(() => useFocusTask(task));
  hook.unmount();
  await act(async () => {
    pending.resolve('ignored');
  });
  expect(commit).not.toHaveBeenCalled();
});

it('stops an indefinitely pending load and ignores results arriving after its deadline', async () => {
  jest.useFakeTimers();
  try {
    const pending = deferred();
    load.mockReturnValueOnce(pending.promise);
    const hook = renderHook(useHarness, { initialProps: { id: 1 } });
    await act(async () => {
      jest.advanceTimersByTime(SCREEN_LOAD_TIMEOUT_MS);
    });
    expect(hook.result.current.failed).toBe(true);
    expect(hook.result.current.loading).toBe(false);
    await act(async () => {
      pending.resolve('too late');
    });
    expect(hook.result.current.value).toBe('');
    expect(hook.result.current.failed).toBe(true);
  } finally {
    jest.useRealTimers();
  }
});
