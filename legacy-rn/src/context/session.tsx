import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  type ReactNode,
} from 'react';

import { useSQLiteContext } from 'expo-sqlite';

import {
  can as roleCan,
  getUserById,
  type AppUser,
  type UserAction,
  type UserRole,
} from '@/db/users';

import { resetOwnerPin, type PinResetResult } from '@/db/app-lock';

const LOCK_KEY = 'app_lock_enabled';
const SESSION_KEY = 'session_user_id';

type SessionValue = {
  user: AppUser | null;
  role: UserRole | null;
  lockEnabled: boolean;
  locked: boolean;
  ready: boolean;
  reload: () => Promise<void>;
  can: (action: UserAction) => boolean;
  signIn: (userId: number, pin: string) => Promise<boolean>;
  signOut: () => Promise<void>;
  resetPin: (
    userId: number,
    pin: string,
    confirmation: string,
    prompt: string,
  ) => Promise<PinResetResult>;
  setLockEnabled: (enabled: boolean) => Promise<void>;
};

const SessionContext = createContext<SessionValue | null>(null);

export function SessionProvider({ children }: { children: ReactNode }) {
  const db = useSQLiteContext();
  const [user, setUser] = useState<AppUser | null>(null);
  const [lockEnabled, setLockState] = useState(false);
  const [ready, setReady] = useState(false);
  /**
   * Personal mode = the user never enabled the app lock AND has no session id
   * at all: legacy single-user behaviour, which must keep working or every
   * existing install that never used the lock is locked out on upgrade.
   *
   * A session that exists but does NOT resolve — locked, deleted, deactivated,
   * or carrying an unrecognised role — is a FAILURE and must never be promoted
   * back to personal mode. That inversion was the audited escalation path:
   * deactivating a user granted them owner rights.
   */
  const [personalMode, setPersonalMode] = useState(true);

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
    const id = Number(sessionRow?.value ?? '');
    const hasSession = Number.isFinite(id) && id > 0;
    setLockState(enabled);
    setPersonalMode(!enabled && !hasSession);
    const found = !enabled && hasSession ? await getUserById(db, id) : null;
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
    // Signing out is an explicit security action: never fall back to personal
    // mode, which would hand the signed-out user owner rights.
    setPersonalMode(false);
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
          const found = await getUserById(db, id);
          // Honour isActive here too: restoring a disabled account as an active
          // session was a second route to bypass the deactivation rule.
          setUser(found && found.isActive ? found : null);
          setPersonalMode(false);
        } else {
          setPersonalMode(true);
        }
      } else {
        setUser(null);
        setPersonalMode(false);
      }
    },
    [db],
  );

  const resetPin = useCallback(
    async (
      userId: number,
      pin: string,
      confirmation: string,
      prompt: string,
    ) => {
      const result = await resetOwnerPin(db, userId, pin, confirmation, prompt);
      if (result === 'reset' && user?.id === userId) {
        setUser(await getUserById(db, userId));
      }
      return result;
    },
    [db, user?.id],
  );

  const value = useMemo<SessionValue>(
    () => ({
      user,
      role: user?.role ?? null,
      lockEnabled,
      locked: lockEnabled && user == null,
      ready,
      reload: load,
      can: (action: UserAction) =>
        roleCan(user?.role ?? (personalMode ? 'owner' : null), action),
      signIn,
      signOut,
      resetPin,
      setLockEnabled,
    }),
    [
      user,
      load,
      lockEnabled,
      personalMode,
      ready,
      signIn,
      signOut,
      resetPin,
      setLockEnabled,
    ],
  );

  return (
    <SessionContext.Provider value={value}>{children}</SessionContext.Provider>
  );
}

// Rendered outside a SessionProvider. Every capability fails closed: a consumer
// that mounts without the provider must not receive owner rights.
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
    reload: async () => {},
    can: () => false,
    signIn: async () => false,
    signOut: async () => {},
    resetPin: async () => 'unavailable',
    setLockEnabled: async () => {},
  };
}
