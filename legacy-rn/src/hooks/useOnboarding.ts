import AsyncStorage from '@react-native-async-storage/async-storage';
import { useCallback, useEffect, useSyncExternalStore } from 'react';

const ONBOARDING_KEY = 'vehico_onboarding_completed';

/**
 * Tracks whether the first-run onboarding flow has been completed.
 * Stored in AsyncStorage so it survives app restarts and is independent
 * of the SQLite database (which may not exist yet on first launch).
 *
 * The flag lives in MODULE scope on purpose. The root gate
 * (`src/app/_layout.tsx`) and every onboarding screen mount this hook
 * separately, and each instance used to keep a private copy. Completing
 * onboarding on a screen therefore left the gate with a stale "not
 * completed" value, and the gate bounced the user straight back to the
 * welcome screen — the same thing a skip would have hit.
 *
 * One shared snapshot keeps every consumer in sync: the gate observes the
 * change immediately and lets the router move on to the app.
 */
let completedState: boolean | null = null;
let loadPromise: Promise<void> | null = null;
const listeners = new Set<() => void>();

function emit() {
  for (const listener of listeners) {
    listener();
  }
}

function subscribe(listener: () => void) {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
}

function getSnapshot(): boolean | null {
  return completedState;
}

/** Reads the persisted flag and broadcasts it to every subscriber. */
function ensureLoaded(force = false): Promise<void> {
  if (loadPromise && !force) {
    return loadPromise;
  }
  loadPromise = AsyncStorage.getItem(ONBOARDING_KEY)
    .then((value) => {
      completedState = value === '1';
    })
    .catch(() => {
      completedState = false;
    })
    .then(() => {
      emit();
    });
  return loadPromise;
}

export function useOnboarding() {
  const completed = useSyncExternalStore(subscribe, getSnapshot, getSnapshot);
  const isLoading = completed === null;

  useEffect(() => {
    void ensureLoaded();
  }, []);

  const markComplete = useCallback(async () => {
    await AsyncStorage.setItem(ONBOARDING_KEY, '1');
    completedState = true;
    emit();
  }, []);

  const reset = useCallback(async () => {
    await AsyncStorage.removeItem(ONBOARDING_KEY);
    completedState = false;
    emit();
  }, []);

  /** Re-reads the persisted flag from storage. */
  const refresh = useCallback(async () => {
    await ensureLoaded(true);
  }, []);

  return {
    completed,
    isLoading,
    markComplete,
    reset,
    refresh,
  };
}
