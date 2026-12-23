import { act, renderHook } from '@testing-library/react-native';
import { afterEach, expect, it, jest } from '@jest/globals';
import { useLogSubmission } from '@/hooks/useLogSubmission';
import type { SQLiteDatabase } from 'expo-sqlite';
let mockAllowed = true;
jest.mock('@/context/session', () => ({
  useSession: () => ({ ready: true, can: () => mockAllowed }),
}));
jest.mock('expo-router', () => ({ useRouter: () => ({ back: jest.fn() }) }));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({ t: (key: string) => key }),
}));
afterEach(() => {
  mockAllowed = true;
});
it('blocks a second submission immediately, including before the next render', () => {
  const hook = renderHook(() => useLogSubmission(false));
  const begin = hook.result.current.begin;
  act(() => {
    expect(begin()).toBe(true);
    expect(begin()).toBe(false);
  });
  expect(hook.result.current.saving).toBe(true);
  act(() => hook.result.current.end());
  act(() => expect(hook.result.current.begin()).toBe(true));
  hook.unmount();
});
it('denies a viewer and refuses a commit after the form unmounts', async () => {
  mockAllowed = false;
  const hook = renderHook(() => useLogSubmission(true));
  expect(hook.result.current.allowed).toBe(false);
  expect(hook.result.current.begin()).toBe(false);
  const commit = hook.result.current.commit;
  hook.unmount();
  const work = jest.fn(async () => undefined);
  await expect(commit({} as SQLiteDatabase, work)).rejects.toThrow(
    'permission denied',
  );
  expect(work).not.toHaveBeenCalled();
});
