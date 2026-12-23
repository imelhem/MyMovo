import { AppLockPinReset } from '@/components/app-lock-pin-reset';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState } from 'react';
import {
  Alert,
  Modal,
  Pressable,
  ScrollView,
  Switch,
  Text,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { FormField } from '@/components/form-field';
import { ThemeScope } from '@/components/theme-scope';
import { useAppTheme } from '@/context/settings';
import { useSession } from '@/context/session';
import {
  createUser,
  getUsers,
  updateUser,
  USER_ROLES,
  type AppUser,
  type UserRole,
} from '@/db/users';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { ScreenHeader } from '@/components/screen-header';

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
  const db = useSQLiteContext();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const { can, user: currentUser, lockEnabled, setLockEnabled } = useSession();
  const [users, setUsers] = useState<AppUser[]>([]);
  const [open, setOpen] = useState(false);
  const [draft, setDraft] = useState<Draft>(EMPTY);

  const ownerProfile =
    currentUser ?? users.find((user) => user.isActive && user.role === 'owner');

  const refresh = useCallback(async () => {
    setUsers(await getUsers(db));
  }, [db]);

  useFocusEffect(
    useCallback(() => {
      void refresh();
    }, [refresh]),
  );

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
      <View className="px-4">
        <ScreenHeader
          title={t('maintenance.users.title')}
          subtitle={t('maintenance.users.subtitle')}
          backTo="/settings"
        />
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

      <View className="flex-1 px-4 pb-4">
        <View className="gap-3 rounded-2xl border border-border bg-card p-4">
          <View className="flex-row items-center gap-3">
            <View className="h-11 w-11 items-center justify-center rounded-full bg-brand/15">
              <Ionicons name="lock-closed" size={20} color={palette.brand} />
            </View>
            <View className="flex-1 gap-0.5">
              <Text className="font-sans-semibold text-base text-foreground">
                {ownerProfile?.name ?? t('maintenance.users.owner')}
              </Text>
              <Text className="font-sans text-xs text-foreground-muted">
                {ownerProfile?.pin != null
                  ? t('maintenance.users.pinSet')
                  : t('maintenance.users.noPinSet')}
              </Text>
            </View>
          </View>
          <Pressable
            accessibilityRole="button"
            onPress={() => {
              if (ownerProfile) openEdit(ownerProfile);
            }}
            className="items-center rounded-xl border border-border bg-background-elevated py-2.5 active:opacity-80"
          >
            <Text className="font-sans-semibold text-sm text-foreground">
              {ownerProfile?.pin != null
                ? t('maintenance.users.changePin')
                : t('maintenance.users.setPin')}
            </Text>
          </Pressable>
          {ownerProfile ? (
            <AppLockPinReset
              userId={ownerProfile.id}
              onReset={() => {
                void refresh().catch(() => Alert.alert(t('common.loadFailed')));
              }}
            />
          ) : null}
        </View>
      </View>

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
                {t('maintenance.users.appLock')}
              </Text>
              <ScrollView
                keyboardShouldPersistTaps="handled"
                contentContainerStyle={{ gap: 3, paddingBottom: 4 }}
              >
                <View style={{ display: 'none' }}>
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
                <View style={{ display: 'none' }}>
                  <View className="flex-row items-center justify-between rounded-2xl border border-border bg-background px-4 py-3">
                    <Text className="font-sans text-base text-foreground">
                      {t('maintenance.users.active')}
                    </Text>
                    <Switch
                      value={draft.isActive}
                      onValueChange={(value) =>
                        setDraft((prev) => ({ ...prev, isActive: value }))
                      }
                      trackColor={{
                        false: palette.border,
                        true: palette.brand,
                      }}
                      thumbColor={palette.foreground}
                    />
                  </View>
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
