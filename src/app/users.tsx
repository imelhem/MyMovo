import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState } from 'react';
import {
  Alert,
  FlatList,
  Modal,
  Pressable,
  ScrollView,
  Switch,
  Text,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { Fab } from '@/components/fab';
import { FormField } from '@/components/form-field';
import { ThemeScope } from '@/components/theme-scope';
import { useAppTheme } from '@/context/settings';
import { useSession } from '@/context/session';
import {
  createUser,
  deleteUser,
  getUsers,
  updateUser,
  USER_ROLES,
  type AppUser,
  type UserRole,
} from '@/db/users';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type Draft = {
  id: number | null;
  name: string;
  role: UserRole;
  pin: string;
  isActive: boolean;
};

const EMPTY: Draft = {
  id: null,
  name: '',
  role: 'driver',
  pin: '',
  isActive: true,
};

export default function UsersScreen() {
  const router = useRouter();
  const db = useSQLiteContext();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const {
    can,
    user: currentUser,
    lockEnabled,
    setLockEnabled,
    signOut,
  } = useSession();
  const [users, setUsers] = useState<AppUser[]>([]);
  const [open, setOpen] = useState(false);
  const [draft, setDraft] = useState<Draft>(EMPTY);

  const refresh = useCallback(async () => {
    setUsers(await getUsers(db));
  }, [db]);

  useFocusEffect(
    useCallback(() => {
      void refresh();
    }, [refresh]),
  );

  function openAdd() {
    setDraft(EMPTY);
    setOpen(true);
  }

  function openEdit(user: AppUser) {
    setDraft({
      id: user.id,
      name: user.name,
      // A corrupt stored role has no privileges; fall back to the least
      // privileged role rather than defaulting to owner.
      role: user.role ?? 'viewer',
      pin: user.pin ?? '',
      isActive: user.isActive,
    });
    setOpen(true);
  }

  async function handleSave() {
    if (draft.name.trim() === '') {
      Alert.alert(
        t('common.validation.required'),
        t('maintenance.users.nameRequired'),
      );
      return;
    }
    const input = {
      name: draft.name.trim(),
      role: draft.role,
      pin: draft.pin.trim() === '' ? null : draft.pin.trim(),
      isActive: draft.isActive,
    };
    if (draft.id != null) {
      await updateUser(db, draft.id, input);
    } else {
      await createUser(db, input);
    }
    setOpen(false);
    await refresh();
  }

  function requestDelete(user: AppUser) {
    Alert.alert(
      t('maintenance.users.deleteTitle'),
      t('maintenance.users.deleteMessage', { name: user.name }),
      [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t('common.delete'),
          style: 'destructive',
          onPress: async () => {
            await deleteUser(db, user.id);
            await refresh();
          },
        },
      ],
    );
  }

  if (!can('manageUsers')) {
    return (
      <SafeAreaView
        edges={['top']}
        className="flex-1 items-center justify-center bg-background"
      >
        <Text className="font-sans text-foreground-muted">
          {t('maintenance.users.noAccess')}
        </Text>
      </SafeAreaView>
    );
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <View className="flex-1">
          <Text className="font-sans-bold text-2xl text-foreground">
            {t('maintenance.users.title')}
          </Text>
          <Text className="font-sans text-xs text-foreground-muted">
            {t('maintenance.users.subtitle')}
          </Text>
        </View>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.close')}
          onPress={() => router.back()}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
        >
          <Ionicons name="close" size={22} color={palette.foreground} />
        </Pressable>
      </View>

      <View className="px-4 pb-2">
        <View className="flex-row items-center justify-between rounded-2xl border border-border bg-card px-4 py-3">
          <View className="flex-1 pe-3">
            <Text className="font-sans-medium text-base text-foreground">
              {t('maintenance.users.lockApp')}
            </Text>
            <Text className="font-sans text-xs text-foreground-muted">
              {t('maintenance.users.lockHint')}
            </Text>
          </View>
          <Switch
            value={lockEnabled}
            onValueChange={(value) => void setLockEnabled(value)}
            trackColor={{ false: palette.border, true: palette.brand }}
            thumbColor={palette.foreground}
          />
        </View>
      </View>

      <FlatList
        data={users}
        keyExtractor={(item) => String(item.id)}
        contentContainerStyle={{ padding: 16, paddingBottom: 120, gap: 12 }}
        ListEmptyComponent={
          <View className="items-center gap-2 px-8 py-24">
            <Ionicons name="people" size={40} color={palette.foregroundMuted} />
            <Text className="font-sans-semibold text-lg text-foreground">
              {t('maintenance.users.emptyTitle')}
            </Text>
          </View>
        }
        renderItem={({ item }) => (
          <Pressable
            accessibilityRole="button"
            onPress={() => openEdit(item)}
            onLongPress={() => requestDelete(item)}
            className="flex-row items-center gap-3 rounded-2xl border border-border bg-card p-4 active:opacity-80"
          >
            <View className="h-11 w-11 items-center justify-center rounded-full bg-brand/15">
              <Ionicons name="person" size={20} color={palette.brand} />
            </View>
            <View className="flex-1 gap-0.5">
              <Text className="font-sans-semibold text-base text-foreground">
                {item.name}
                {currentUser?.id === item.id ? (
                  <Text className="font-sans text-xs text-brand">
                    {' '}
                    {t('maintenance.users.you')}
                  </Text>
                ) : null}
              </Text>
              <Text className="font-sans text-xs text-foreground-muted">
                {t(`maintenance.users.role.${item.role}`)}
                {item.pin != null ? ` · ${t('maintenance.users.pinSet')}` : ''}
                {!item.isActive ? ` · ${t('maintenance.users.inactive')}` : ''}
              </Text>
            </View>
            <Ionicons name="pencil" size={16} color={palette.foregroundMuted} />
          </Pressable>
        )}
      />

      {lockEnabled ? (
        <Pressable
          accessibilityRole="button"
          onPress={() => void signOut()}
          className="mx-4 mb-4 items-center rounded-2xl border border-border bg-card py-3.5 active:opacity-80"
        >
          <Text className="font-sans-semibold text-sm text-foreground">
            {t('maintenance.users.signOut')}
          </Text>
        </Pressable>
      ) : null}

      <Fab onPress={openAdd} />

      <Modal
        visible={open}
        transparent
        animationType="fade"
        onRequestClose={() => setOpen(false)}
      >
        <ThemeScope className="flex-1">
          <View className="flex-1 items-center justify-center bg-black/60 px-6">
            <View className="w-full rounded-[20px] border border-border bg-card p-4">
              <Text className="pb-3 font-sans-bold text-lg text-foreground">
                {draft.id != null
                  ? t('maintenance.users.edit')
                  : t('maintenance.users.add')}
              </Text>
              <ScrollView
                keyboardShouldPersistTaps="handled"
                contentContainerStyle={{ gap: 3, paddingBottom: 4 }}
              >
                <FormField
                  label={t('maintenance.users.name')}
                  value={draft.name}
                  onChangeText={(text) =>
                    setDraft((prev) => ({ ...prev, name: text }))
                  }
                  placeholder={t('maintenance.users.namePlaceholder')}
                  autoCapitalize="words"
                />
                <View className="gap-1.5 py-1">
                  <Text className="font-sans-medium text-sm text-foreground">
                    {t('maintenance.users.roleLabel')}
                  </Text>
                  <View className="flex-row flex-wrap gap-2">
                    {USER_ROLES.map((role) => {
                      const active = role === draft.role;
                      return (
                        <Pressable
                          key={role}
                          accessibilityRole="radio"
                          accessibilityState={{ selected: active }}
                          onPress={() =>
                            setDraft((prev) => ({ ...prev, role }))
                          }
                          className={`rounded-full border px-3 py-1.5 ${
                            active
                              ? 'border-brand bg-brand'
                              : 'border-border bg-background-elevated'
                          }`}
                        >
                          <Text
                            className={`text-sm ${
                              active
                                ? 'font-sans-semibold text-on-brand'
                                : 'font-sans text-foreground'
                            }`}
                          >
                            {t(`maintenance.users.role.${role}`)}
                          </Text>
                        </Pressable>
                      );
                    })}
                  </View>
                  <Text className="font-sans text-xs text-foreground-muted">
                    {t(`maintenance.users.roleHint.${draft.role}`)}
                  </Text>
                </View>
                <FormField
                  label={t('maintenance.users.pin')}
                  value={draft.pin}
                  onChangeText={(text) =>
                    setDraft((prev) => ({ ...prev, pin: text }))
                  }
                  placeholder={t('maintenance.users.pinPlaceholder')}
                  keyboardType="number-pad"
                  secureTextEntry
                  mono
                />
                <View className="flex-row items-center justify-between rounded-2xl border border-border bg-background px-4 py-3">
                  <Text className="font-sans text-base text-foreground">
                    {t('maintenance.users.active')}
                  </Text>
                  <Switch
                    value={draft.isActive}
                    onValueChange={(value) =>
                      setDraft((prev) => ({ ...prev, isActive: value }))
                    }
                    trackColor={{ false: palette.border, true: palette.brand }}
                    thumbColor={palette.foreground}
                  />
                </View>
              </ScrollView>
              <View className="mt-3 flex-row gap-2">
                <Pressable
                  accessibilityRole="button"
                  onPress={() => setOpen(false)}
                  className="flex-1 items-center rounded-2xl border border-border bg-background-elevated py-3 active:opacity-80"
                >
                  <Text className="font-sans-semibold text-sm text-foreground">
                    {t('common.cancel')}
                  </Text>
                </Pressable>
                <Pressable
                  accessibilityRole="button"
                  onPress={() => void handleSave()}
                  className="flex-1 items-center rounded-2xl bg-brand py-3 active:opacity-90"
                >
                  <Text className="font-sans-semibold text-sm text-on-brand">
                    {t('common.save')}
                  </Text>
                </Pressable>
              </View>
            </View>
          </View>
        </ThemeScope>
      </Modal>
    </SafeAreaView>
  );
}
