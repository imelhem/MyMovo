import { useCallback, useRef, useState } from 'react';
import { useFocusEffect } from 'expo-router';

export type FocusTask = (isCurrent: () => boolean) => Promise<void>;
export const SCREEN_LOAD_TIMEOUT_MS = 30_000;

/** Blur, changed parameters and retries invalidate old reads, including late timeout results. */
export function useFocusTask(task: FocusTask) {
  const generation = useRef(0);
  const focused = useRef(false);
  const [state, setState] = useState({ task, loading: true, failed: false });
  const refresh = useCallback(async () => {
    if (!focused.current) return;
    const request = ++generation.current;
    let finished = false;
    const current = () =>
      !finished && focused.current && generation.current === request;
    let timeout: ReturnType<typeof setTimeout> | undefined;
    setState({ task, loading: true, failed: false });
    try {
      await Promise.race([
        task(current),
        new Promise<never>((_resolve, reject) => {
          timeout = setTimeout(
            () => reject(new Error('Screen data load timed out')),
            SCREEN_LOAD_TIMEOUT_MS,
          );
        }),
      ]);
      if (current()) setState({ task, loading: false, failed: false });
    } catch (error) {
      if (current()) {
        console.error('Screen data load failed:', error);
        setState({ task, loading: false, failed: true });
      }
    } finally {
      finished = true;
      if (timeout != null) clearTimeout(timeout);
    }
  }, [task]);
  useFocusEffect(
    useCallback(() => {
      focused.current = true;
      void refresh();
      return () => {
        focused.current = false;
        generation.current++;
      };
    }, [refresh]),
  );
  return {
    loading: state.task !== task || state.loading,
    failed: state.task === task && state.failed,
    refresh,
    retry: () => {
      void refresh();
    },
  };
}
