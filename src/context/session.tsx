import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react';

import { useSQLiteContext } from 'expo-sqlite';

import {
  can as roleCan,
  getUserById,
  type AppUser,
  type UserAction,
  type UserRole,
} from '@/db/users';

const LOCK_KEY = 'app_lock_enabled';
const SESSION_KEY = 'session_user_id';

type SessionValue = {
  user: AppUser | null;
  role: UserRole | null;
  lockEnabled: boolean;
  locked: boolean;
  ready: boolean;
  can: (action: UserAction) => boolean;
  signIn: (userId: number, pin: string) => Promise<boolean>;
  signOut: () => Promise<void>;
  setLockEnabled: (enabled: boolean) => Promise<void>;
};

const SessionContext = createContext<SessionValue | null>(null);

export function SessionProvider({ children }: { children: ReactNode }) {
  const db = useSQLiteContext();
  const [user, setUser] = useState<AppUser | null>(null);
  const [lockEnabled, setLockState] = useState(false);
  const [ready, setReady] = useState(false);

  const load = useCallback(async () => {
    const lockRow = await db.getFirstAsync<{ value: string }>(
      'SELECT value FROM app_settings WHERE key = ?',
      LOCK_KEY,
    );
    const sessionRow = await db.getFirstAsync<{ value: string }>(
      'SELECT value FROM app_settings WHERE key = ?',
      SESSION_KEY,
    );
    const enabled = lockRow?.value === '1';
    setLockState(enabled);
    const id = Number(sessionRow?.value ?? '');
    const found =
      !enabled && Number.isFinite(id) && id > 0
        ? await getUserById(db, id)
        : null;
    setUser(found && found.isActive ? found : null);
    setReady(true);
  }, [db]);

  useEffect(() => {
    const timer = setTimeout(() => {
      void load();
    }, 0);
    return () => clearTimeout(timer);
  }, [load]);

  const signIn = useCallback(
    async (userId: number, pin: string) => {
      const found = await getUserById(db, userId);
      if (!found || !found.isActive) {
        return false;
      }
      if (found.pin != null && found.pin !== pin) {
        return false;
      }
      await db.runAsync(
        `INSERT OR REPLACE INTO app_settings (key, value, updated_at)
         VALUES (?, ?, datetime('now'))`,
        SESSION_KEY,
        String(userId),
      );
      setUser(found);
      return true;
    },
    [db],
  );

  const signOut = useCallback(async () => {
    await db.runAsync('DELETE FROM app_settings WHERE key = ?', SESSION_KEY);
    setUser(null);
  }, [db]);

  const setLockEnabled = useCallback(
    async (enabled: boolean) => {
      await db.runAsync(
        `INSERT OR REPLACE INTO app_settings (key, value, updated_at)
         VALUES (?, ?, datetime('now'))`,
        LOCK_KEY,
        enabled ? '1' : '0',
      );
      setLockState(enabled);
      if (!enabled) {
        const sessionRow = await db.getFirstAsync<{ value: string }>(
          'SELECT value FROM app_settings WHERE key = ?',
          SESSION_KEY,
        );
        const id = Number(sessionRow?.value ?? '');
        if (Number.isFinite(id) && id > 0) {
          setUser(await getUserById(db, id));
        }
      } else {
        setUser(null);
      }
    },
    [db],
  );

  const value = useMemo<SessionValue>(
    () => ({
      user,
      role: user?.role ?? null,
      lockEnabled,
      locked: lockEnabled && user == null,
      ready,
      can: (action: UserAction) => roleCan(user?.role ?? null, action),
      signIn,
      signOut,
      setLockEnabled,
    }),
    [user, lockEnabled, ready, signIn, signOut, setLockEnabled],
  );

  return <SessionContext.Provider value={value}>{children}</SessionContext.Provider>;
}

export function useSession(): SessionValue {
  const value = useContext(SessionContext);
  if (value) {
    return value;
  }
  return {
    user: null,
    role: null,
    lockEnabled: false,
    locked: false,
    ready: true,
    can: () => true,
    signIn: async () => false,
    signOut: async () => {},
    setLockEnabled: async () => {},
  };
}
