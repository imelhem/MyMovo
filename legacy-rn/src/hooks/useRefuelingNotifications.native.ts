import { useEffect, useRef } from 'react';
import { AppState, Platform } from 'react-native';
import { usePathname } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useAppSettings } from '@/context/settings';
import { configureNotifications } from '@/services/notifications';
import { syncRefuelingNotifications } from '@/services/refueling-notifications';

/** Reconcile after saves/navigation, preference changes, and foreground return. */
export function useRefuelingNotifications() {
  const db = useSQLiteContext();
  const pathname = usePathname();
  const { settings } = useAppSettings();
  const configured = useRef<Promise<unknown> | null>(null);
  useEffect(() => {
    if (Platform.OS === 'web') return;
    let active = true;
    const sync = () => {
      configured.current ??= configureNotifications().catch((error) => {
        configured.current = null;
        throw error;
      });
      void configured.current
        .then(async () => {
          if (!active) return;
          await syncRefuelingNotifications(db);
        })
        .catch(() => {});
    };
    sync();
    const listener = AppState.addEventListener('change', (state) => {
      if (state === 'active') sync();
    });
    return () => {
      active = false;
      listener.remove();
    };
  }, [
    db,
    pathname,
    settings.reminderRefueling,
    settings.reminderTime,
    settings.language,
  ]);
}
