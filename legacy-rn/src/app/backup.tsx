import { usePurchases } from '@/purchases/context';
import { RadioPressable } from '@/components/radio-pressable';
import { useAppAlert } from '@/hooks/useAppAlert';
import { BrandText as Text } from '@/components/brand-text';
/**
 * Backup & restore — export, import and manage backup files.
 *
 * The heavy lifting lives in `@/backup` (payload building, encryption,
 * validation, restore). This screen only orchestrates it and presents the
 * result: what backups exist, how big they are, and what happened.
 */
import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useRef, useState } from 'react';
import {
  ActivityIndicator,
  Pressable,
  Platform,
  ScrollView,
  TextInput,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import {
  BackupError,
  exportBackup,
  deleteBackupFile,
  inspectBackup,
  listBackups,
  pickBackupFile,
  restoreBackup,
  shareBackup,
} from '@/backup';
import { confirmBackupRestore } from '@/backup/confirm-restore';
import { useSession } from '@/context/session';
import { useAppSettings, useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { useScaledFontSize } from '@/hooks/useDynamicType';
import { ScreenHeader } from '@/components/screen-header';
import { appVersionLabel } from '@/utils/app-version';

type StoredBackup = {
  uri: string;
  name: string;
  sizeBytes: number;
  modifiedAt: number;
};

function formatBytes(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
  return `${(bytes / (1024 * 1024)).toFixed(2)} MB`;
}

function formatDate(epochMs: number): string {
  if (!epochMs) return '—';
  return new Date(epochMs).toLocaleString();
}

export default function BackupScreen() {
  const db = useSQLiteContext();
  const router = useRouter();
  const purchases = usePurchases();
  function requiresPro() {
    if (purchases.supported && (!purchases.ready || !purchases.hasPro)) {
      router.push('/pro');
      return true;
    }
    return false;
  }
  const { alert, dialog, rememberFocus } = useAppAlert();
  const passwordInput = useRef<TextInput>(null);
  const [passwordError, setPasswordError] = useState(false);
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const { reload: reloadSettings } = useAppSettings();
  const { reload: reloadSession } = useSession();
  const operation = useRef(false);

  const bodySize = useScaledFontSize(14, { max: 17 });
  const captionSize = useScaledFontSize(12, { max: 15 });

  const [backups, setBackups] = useState<StoredBackup[]>([]);
  const [loading, setLoading] = useState(true);
  const [operationKind, setOperationKind] = useState<
    'export' | 'restore' | 'share' | 'delete' | null
  >(null);
  const busy = operationKind !== null;
  const [encrypted, setEncrypted] = useState(false);
  const [password, setPassword] = useState('');

  function beginOperation(kind: 'export' | 'restore' | 'share' | 'delete') {
    if (operation.current) return false;
    rememberFocus();
    operation.current = true;
    setOperationKind(kind);
    return true;
  }
  function finishOperation() {
    operation.current = false;
    setOperationKind(null);
  }

  const refresh = useCallback(async () => {
    const list = await listBackups();
    setBackups(list);
    setLoading(false);
  }, []);

  useFocusEffect(
    useCallback(() => {
      let active = true;
      refresh()
        .then(() => {
          if (active) setLoading(false);
        })
        .catch(() => {
          if (active) setLoading(false);
        });
      return () => {
        active = false;
      };
    }, [refresh]),
  );

  /** Maps a BackupError code onto the localized message. */
  function errorMessage(error: unknown): string {
    if (error instanceof BackupError) {
      const key = `backup.errors.${error.code}`;
      const translated = t(key);
      return translated === key ? t('backup.errors.unknown') : translated;
    }
    return t('backup.errors.unknown');
  }

  async function handleExport() {
    if (requiresPro()) return;
    if (encrypted && password.trim() === '') {
      setPasswordError(true);
      passwordInput.current?.focus();
      return;
    }
    if (!beginOperation('export')) return;
    try {
      const result = await exportBackup(db, {
        encrypt: encrypted,
        password: encrypted ? password : undefined,
      });
      await refresh();
      alert(
        t('backup.export.title'),
        t('backup.status.exportedSaved', {
          size: formatBytes(result.sizeBytes),
          name: result.uri.split('/').pop() ?? result.uri,
        }),
      );
    } catch (error) {
      alert(t('common.error'), errorMessage(error));
    } finally {
      finishOperation();
    }
  }

  async function handleShare(entry: StoredBackup) {
    if (!beginOperation('share')) return;
    try {
      const shared = await shareBackup({ uri: entry.uri, name: entry.name });
      if (!shared)
        alert(t('common.error'), t('backup.errors.share_unavailable'));
    } catch (error) {
      alert(t('common.error'), errorMessage(error));
    } finally {
      finishOperation();
    }
  }

  async function handleDelete(entry: StoredBackup) {
    if (!beginOperation('delete')) return;
    try {
      const confirmed = await new Promise<boolean>((resolve) => {
        alert(
          t('backup.saved.deleteTitle'),
          t('backup.saved.deleteMessage', { name: entry.name }),
          [
            {
              text: t('common.cancel'),
              style: 'cancel',
              onPress: () => resolve(false),
            },
            {
              text: t('common.delete'),
              style: 'destructive',
              onPress: () => resolve(true),
            },
          ],
          { cancelable: true, onDismiss: () => resolve(false) },
        );
      });
      if (!confirmed) return;
      await deleteBackupFile(entry.uri);
      await refresh();
    } catch {
      alert(t('common.error'), t('backup.errors.delete_failed'));
    } finally {
      finishOperation();
    }
  }

  async function handleImport(storedUri?: string) {
    if (requiresPro()) return;
    if (!beginOperation('restore')) return;
    try {
      const uri = storedUri ?? (await pickBackupFile());
      if (!uri) {
        return;
      }
      const inspected = await inspectBackup(uri);
      if (inspected.encrypted && password.trim() === '') {
        alert(t('backup.password.title'), t('backup.status.passwordRequired'));
        return;
      }
      const name =
        backups.find((entry) => entry.uri === uri)?.name ??
        decodeURIComponent(uri.split('/').pop() ?? uri);
      const mode = await confirmBackupRestore(t, name, alert);
      if (!mode) {
        return;
      }
      const outcome = await restoreBackup(db, uri, {
        mode,
        password: password.trim() === '' ? undefined : password,
      });
      let refreshFailed = false;
      try {
        await reloadSettings();
        await reloadSession();
        await refresh();
      } catch {
        refreshFailed = true;
      }
      const inserted = Object.values(outcome.inserted).reduce(
        (a, b) => a + b,
        0,
      );
      const skipped = Object.values(outcome.skipped).reduce((a, b) => a + b, 0);
      alert(
        t('backup.import.title'),
        t('backup.status.imported', { inserted, skipped }) +
          (refreshFailed ? `\n${t('backup.status.restartRequired')}` : ''),
      );
    } catch (error) {
      alert(t('common.error'), errorMessage(error));
    } finally {
      finishOperation();
    }
  }

  if (loading) {
    return (
      <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      </SafeAreaView>
    );
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      {dialog}
      <View className="px-4">
        <ScreenHeader
          title={t('backup.title')}
          subtitle={t('backup.subtitle')}
          backTo="/settings"
        />
      </View>

      <ScrollView contentContainerClassName="gap-4 px-4 pb-24 pt-1">
        {/* Export */}
        <View className="gap-3 rounded-2xl border border-border bg-card p-4">
          <Text
            style={{ fontSize: bodySize }}
            className="font-sans-semibold text-foreground"
          >
            {t('backup.export.title')}
          </Text>

          <View
            accessibilityRole="radiogroup"
            accessibilityLabel={t('backup.export.title')}
            className="gap-3"
          >
            <RadioPressable
              checked={!encrypted}
              onPress={() => setEncrypted(false)}
              className="flex-row items-center gap-3 rounded-xl px-2 py-2 active:opacity-80"
            >
              <Ionicons
                name={encrypted ? 'radio-button-off' : 'radio-button-on'}
                size={20}
                color={encrypted ? palette.foregroundMuted : palette.brand}
              />
              <View className="flex-1">
                <Text
                  style={{ fontSize: bodySize }}
                  className="font-sans-medium text-foreground"
                >
                  {t('backup.export.plain')}
                </Text>
                <Text
                  style={{ fontSize: captionSize }}
                  className="font-sans text-foreground-muted"
                >
                  {t('backup.export.plainHint')}
                </Text>
              </View>
            </RadioPressable>

            <RadioPressable
              checked={encrypted}
              onPress={() => setEncrypted(true)}
              className="flex-row items-center gap-3 rounded-xl px-2 py-2 active:opacity-80"
            >
              <Ionicons
                name={encrypted ? 'radio-button-on' : 'radio-button-off'}
                size={20}
                color={encrypted ? palette.brand : palette.foregroundMuted}
              />
              <View className="flex-1">
                <Text
                  style={{ fontSize: bodySize }}
                  className="font-sans-medium text-foreground"
                >
                  {t('backup.export.encrypted')}
                </Text>
                <Text
                  style={{ fontSize: captionSize }}
                  className="font-sans text-foreground-muted"
                >
                  {t('backup.export.encryptedHint')}
                </Text>
              </View>
            </RadioPressable>
          </View>

          {encrypted ? (
            <TextInput
              accessibilityLabel={t('backup.password.label')}
              accessibilityHint={
                passwordError ? t('backup.errors.empty_password') : undefined
              }
              {...(Platform.OS === 'web'
                ? {
                    'aria-invalid': passwordError,
                    'aria-describedby': passwordError
                      ? 'backup-password-error'
                      : undefined,
                  }
                : {})}
              ref={passwordInput}
              value={password}
              onChangeText={(value) => {
                setPassword(value);
                setPasswordError(false);
              }}
              placeholder={t('backup.password.placeholder')}
              placeholderTextColor={palette.foregroundMuted}
              editable={!busy}
              secureTextEntry
              autoCapitalize="none"
              autoCorrect={false}
              className="rounded-xl border border-border bg-background px-3 py-3 font-sans text-foreground"
              style={{ fontSize: bodySize }}
            />
          ) : null}
          {encrypted && passwordError ? (
            <Text
              accessibilityRole="alert"
              nativeID="backup-password-error"
              className="font-sans text-sm text-foreground"
            >
              {t('backup.errors.empty_password')}
            </Text>
          ) : null}

          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('backup.export.action')}
            onPress={handleExport}
            disabled={busy}
            className="flex-row items-center justify-center gap-2 rounded-2xl bg-brand py-4 active:opacity-90 disabled:opacity-50"
          >
            <Ionicons
              name="download-outline"
              size={20}
              color={palette.onBrand}
            />
            <Text
              style={{ fontSize: bodySize }}
              className="font-sans-semibold text-on-brand"
            >
              {operationKind === 'export'
                ? t('backup.status.exporting')
                : t('backup.export.action')}
            </Text>
          </Pressable>
        </View>

        {/* Import */}
        <View className="gap-3 rounded-2xl border border-border bg-card p-4">
          <Text
            style={{ fontSize: bodySize }}
            className="font-sans-semibold text-foreground"
          >
            {t('backup.import.title')}
          </Text>
          <Text
            style={{ fontSize: captionSize }}
            className="font-sans text-foreground-muted"
          >
            {t('backup.import.mergeHint')}
          </Text>
          <TextInput
            accessibilityLabel={t('backup.password.importLabel')}
            value={password}
            onChangeText={setPassword}
            placeholder={t('backup.password.importPlaceholder')}
            placeholderTextColor={palette.foregroundMuted}
            secureTextEntry
            autoCapitalize="none"
            autoCorrect={false}
            className="rounded-xl border border-border bg-background px-3 py-3 font-sans text-foreground"
            style={{ fontSize: bodySize }}
          />
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('backup.import.action')}
            onPress={() => void handleImport()}
            disabled={busy}
            className="flex-row items-center justify-center gap-2 rounded-2xl border border-border bg-background-elevated py-4 active:opacity-80 disabled:opacity-50"
          >
            <Ionicons
              name="cloud-upload-outline"
              size={20}
              color={palette.brand}
            />
            <Text
              style={{ fontSize: bodySize }}
              className="font-sans-semibold text-foreground"
            >
              {operationKind === 'restore'
                ? t('backup.status.importing')
                : t('backup.import.action')}
            </Text>
          </Pressable>
        </View>

        {/* Stored backups */}
        <View className="gap-3">
          <Text
            style={{ fontSize: bodySize }}
            className="font-sans-semibold text-foreground"
          >
            {t('backup.saved.title')}
          </Text>
          {backups.length === 0 ? (
            <View className="items-center gap-2 px-8 py-16">
              <Ionicons
                name="archive-outline"
                size={40}
                color={palette.foregroundMuted}
              />
              <Text
                style={{ fontSize: captionSize }}
                className="text-center font-sans text-foreground-muted"
              >
                {t('backup.saved.title')}
              </Text>
            </View>
          ) : (
            backups.map((entry) => (
              <View
                key={entry.uri}
                className="gap-3 rounded-2xl border border-border bg-card p-4"
              >
                <View className="flex-row items-center gap-3">
                  <View className="h-10 w-10 items-center justify-center rounded-xl bg-background-elevated">
                    <Ionicons
                      name="document-text-outline"
                      size={20}
                      color={palette.brand}
                    />
                  </View>
                  <View className="flex-1">
                    <Text
                      numberOfLines={1}
                      style={{ fontSize: bodySize }}
                      className="font-sans-medium text-foreground"
                    >
                      {entry.name}
                    </Text>
                    <Text
                      style={{ fontSize: captionSize }}
                      className="font-mono text-foreground-muted"
                    >
                      {formatBytes(entry.sizeBytes)} ·{' '}
                      {formatDate(entry.modifiedAt)}
                    </Text>
                  </View>
                </View>
                <View className="flex-row justify-end gap-2 border-t border-border pt-2">
                  <Pressable
                    accessibilityRole="button"
                    accessibilityLabel={t('backup.saved.restoreFile', {
                      name: entry.name,
                    })}
                    disabled={busy}
                    onPress={() => void handleImport(entry.uri)}
                    className="h-12 w-12 items-center justify-center rounded-full bg-background-elevated active:opacity-70 disabled:opacity-50"
                  >
                    <Ionicons
                      name="refresh-outline"
                      size={18}
                      color={palette.brand}
                    />
                  </Pressable>
                  <Pressable
                    accessibilityRole="button"
                    accessibilityLabel={t('backup.export.shareTitle')}
                    onPress={() => void handleShare(entry)}
                    disabled={busy}
                    className="h-12 w-12 items-center justify-center rounded-full bg-background-elevated active:opacity-70 disabled:opacity-50"
                  >
                    <Ionicons
                      name="share-outline"
                      size={18}
                      color={palette.foreground}
                    />
                  </Pressable>
                  <Pressable
                    accessibilityRole="button"
                    accessibilityLabel={t('backup.saved.deleteFile', {
                      name: entry.name,
                    })}
                    disabled={busy}
                    onPress={() => void handleDelete(entry)}
                    className="h-12 w-12 items-center justify-center rounded-full bg-background-elevated active:opacity-70 disabled:opacity-50"
                  >
                    <Ionicons
                      name="trash-outline"
                      size={18}
                      color={palette.danger}
                    />
                  </Pressable>
                </View>
              </View>
            ))
          )}
        </View>

        {/* Footer */}
        <View className="mt-6 px-4 pb-16">
          <View className="h-px w-full bg-border" />
          <View className="mt-6 flex-row items-center justify-center gap-4 px-4">
            <Text
              style={{ fontSize: captionSize }}
              className="font-sans text-foreground-muted"
            >
              {t('common.appName')}
            </Text>
            <Text
              style={{ fontSize: captionSize }}
              className="font-sans text-foreground-muted"
            >
              {appVersionLabel()}
            </Text>
          </View>
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}
