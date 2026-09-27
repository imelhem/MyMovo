import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useState } from 'react';
import {
  KeyboardAvoidingView,
  Platform,
  Pressable,
  ScrollView,
  Text,
  TextInput,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { useAppTheme } from '@/context/settings';
import { useSession } from '@/context/session';
import { getUsers, type AppUser } from '@/db/users';
import { useAppTranslation } from '@/i18n/useAppTranslation';

export default function LockScreen() {
  const router = useRouter();
  const db = useSQLiteContext();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const { signIn, locked, lockEnabled } = useSession();
  const [users, setUsers] = useState<AppUser[]>([]);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [pin, setPin] = useState('');
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    getUsers(db).then((list) => {
      if (!active) return;
      const usable = list.filter((user) => user.isActive);
      setUsers(usable);
      setSelectedId((prev) => prev ?? usable[0]?.id ?? null);
    });
    return () => {
      active = false;
    };
  }, [db]);

  useEffect(() => {
    if (!lockEnabled) {
      router.replace('/');
    }
  }, [lockEnabled, router]);

  const selected = users.find((user) => user.id === selectedId) ?? null;
  const needsPin = selected?.pin != null;

  async function handleUnlock() {
    if (selectedId == null) {
      return;
    }
    const ok = await signIn(selectedId, pin.trim());
    if (!ok) {
      setError(t('maintenance.lock.wrongPin'));
      setPin('');
      return;
    }
    setError(null);
    setPin('');
    router.replace('/');
  }

  if (!locked) {
    return null;
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <KeyboardAvoidingView
        behavior={Platform.OS === 'ios' ? 'padding' : undefined}
        className="flex-1"
      >
        <ScrollView contentContainerStyle={{ padding: 24, gap: 4 }}>
          <View className="items-center gap-2 pb-8 pt-12">
            <View className="h-16 w-16 items-center justify-center rounded-full bg-brand/15">
              <Ionicons name="lock-closed" size={28} color={palette.brand} />
            </View>
            <Text className="font-sans-bold text-2xl text-foreground">
              {t('common.appName')}
            </Text>
            <Text className="font-mono text-xs uppercase tracking-widest text-brand">
              {t('common.appSlogan')}
            </Text>
            <Text className="pt-2 text-center font-sans text-sm text-foreground-muted">
              {t('maintenance.lock.subtitle')}
            </Text>
          </View>

          <View className="gap-2">
            {users.map((user) => {
              const active = user.id === selectedId;
              return (
                <Pressable
                  key={user.id}
                  accessibilityRole="radio"
                  accessibilityState={{ selected: active }}
                  onPress={() => {
                    setSelectedId(user.id);
                    setPin('');
                    setError(null);
                  }}
                  className={`flex-row items-center gap-3 rounded-2xl border px-4 py-3 ${
                    active ? 'border-brand bg-card' : 'border-border bg-background-elevated'
                  }`}
                >
                  <Ionicons
                    name="person"
                    size={20}
                    color={active ? palette.brand : palette.foregroundMuted}
                  />
                  <Text className="flex-1 font-sans-medium text-base text-foreground">
                    {user.name}
                  </Text>
                  <Text className="font-sans text-xs text-foreground-muted">
                    {t(`maintenance.users.role.${user.role}`)}
                  </Text>
                </Pressable>
              );
            })}
          </View>

          {needsPin ? (
            <View className="gap-1.5 pt-4">
              <Text className="font-sans-medium text-sm text-foreground">
                {t('maintenance.lock.pin')}
              </Text>
              <TextInput
                value={pin}
                onChangeText={(text) => {
                  setPin(text);
                  setError(null);
                }}
                placeholder="••••"
                placeholderTextColor={palette.foregroundMuted}
                keyboardType="number-pad"
                secureTextEntry
                className="rounded-2xl border border-border bg-card px-4 py-3 font-mono text-lg text-foreground"
              />
              {error ? (
                <Text className="font-sans text-xs text-danger">{error}</Text>
              ) : null}
            </View>
          ) : null}

          <Pressable
            accessibilityRole="button"
            onPress={() => void handleUnlock()}
            className="mt-6 items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {t('maintenance.lock.unlock')}
            </Text>
          </Pressable>
        </ScrollView>
      </KeyboardAvoidingView>
    </SafeAreaView>
  );
}
