import { useEffect, useLayoutEffect, useRef, useState } from 'react';
import { useSession } from '@/context/session';
import { saveAuthorizedLog } from '@/db/logSave';
import type { SQLiteDatabase } from 'expo-sqlite';
import { Pressable, Text, View } from 'react-native';
import { useRouter } from 'expo-router';
import { useAppTranslation } from '@/i18n/useAppTranslation';

export function useLogSubmission(editing: boolean) {
  const { can, ready } = useSession();
  const action = editing ? ('edit' as const) : ('create' as const);
  const permission = useRef({ can, ready, action });
  useLayoutEffect(() => {
    permission.current = { can, ready, action };
  }, [can, ready, action]);
  const active = useRef(true);
  const busy = useRef(false);
  const [saving, setSaving] = useState(false);
  useEffect(() => {
    active.current = true;
    return () => {
      active.current = false;
    };
  }, []);
  const authorize = () =>
    active.current &&
    permission.current.ready &&
    permission.current.can(permission.current.action);
  return {
    saving,
    allowed: ready && can(action),
    isCurrent: () => active.current,
    begin: () => {
      if (busy.current || !authorize()) return false;
      busy.current = true;
      setSaving(true);
      return true;
    },
    end: () => {
      busy.current = false;
      if (active.current) setSaving(false);
    },
    commit: <T,>(
      db: SQLiteDatabase,
      work: (tx: SQLiteDatabase) => Promise<T>,
    ) => saveAuthorizedLog(db, authorize, work),
  };
}

export function LogPermissionDenied() {
  const router = useRouter();
  const { t } = useAppTranslation();
  return (
    <View className="flex-1 items-center justify-center gap-4 bg-background p-6">
      <Text
        accessibilityRole="alert"
        className="font-sans text-base text-foreground"
      >
        {t('maintenance.users.readOnlyHint')}
      </Text>
      <Pressable
        accessibilityRole="button"
        onPress={() => router.back()}
        className="rounded-xl bg-brand p-4"
      >
        <Text className="font-sans-semibold text-on-brand">
          {t('common.close')}
        </Text>
      </Pressable>
    </View>
  );
}
