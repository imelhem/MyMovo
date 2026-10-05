import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState, type ReactNode } from 'react';
import {
  ActivityIndicator,
  Alert,
  Pressable,
  ScrollView,
  Text,
  TextInput,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import {
  BackupError,
  exportBackup,
  listBackups,
  pickBackupFile,
  restoreBackup,
  shareBackup,
  type RestoreMode,
} from '@/backup';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';

/** Which operation is currently running, so only one button is ever enabled. */
type Busy = 'none' | 'export' | 'import' | 'encrypting' | 'decrypting';

type BackupEntry = {
  name: string;
  uri: string;
  sizeBytes: number;
  modifiedAt: number;
};

function Section({ title, children }: { title: string; children: ReactNode }) {
  return (
    <View className="gap-2">
      <Text className="px-2 font-sans-medium text-xs uppercase tracking-wider text-foreground-muted">
        {title}
      </Text>
      <View className="gap-3 rounded-3xl border border-border bg-card p-4">
        {children}
      </View>
    </View>
  );
}

function PrimaryButton({
  icon,
  label,
  onPress,
  disabled,
  loading,
}: {
  icon: keyof typeof Ionicons.glyphMap;
  label: string;
  onPress: () => void;
  disabled?: boolean;
  loading?: boolean;
}) {
  const { palette } = useAppTheme();
  const muted = disabled || loading;
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityState={{ disabled: Boolean(muted), busy: Boolean(loading) }}
      disabled={Boolean(muted)}
      onPress={onPress}
      className={`flex-row items-center justify-center gap-2 rounded-2xl bg-brand px-4 py-3.5 active:opacity-80 ${
        muted ? 'opacity-40' : ''
      }`}
    >
      {loading ? (
        <ActivityIndicator color={palette.onBrand} size="small" />
      ) : (
        <Ionicons name={icon} size={18} color={palette.onBrand} />
      )}
      <Text className="font-sans-semibold text-on-brand">{label}</Text>
    </Pressable>
  );
}

/** A selectable pill. Used for export type and restore mode. */
function Choice<T extends string>({
  value,
  option,
  onSelect,
}: {
  value: T;
  option: { value: T; label: string; hint?: string };
  onSelect: (next: T) => void;
}) {
  const selected = value === option.value;
  return (
    <Pressable
      accessibilityRole="radio"
      accessibilityState={{ selected }}
      onPress={() => onSelect(option.value)}
      className={`flex-1 gap-1 rounded-2xl border px-3 py-3 active:opacity-70 ${
        selected ? 'border-brand bg-background-elevated' : 'border-border'
      }`}
    >
      <Text
        className={`text-sm ${selected ? 'font-sans-semibold text-foreground' : 'font-sans-medium text-foreground-muted'}`}
      >
        {option.label}
      </Text>
      {option.hint ? (
        <Text className="font-sans text-xs text-foreground-muted">
          {option.hint}
        </Text>
      ) : null}
    </Pressable>
  );
}

/**
 * Backup handles are opaque and platform-specific: `file:///.../name.mymovo`
 * on native, `idb:name.mymovo` on web. Anything that needs a display name has
 * to cope with both, and neither can be split on `/` alone.
 */
function fileNameFromUri(uri: string): string {
  const tail = uri.split('/').pop() ?? uri;
  return tail.startsWith('idb:') ? tail.slice(4) : tail;
}

function formatBytes(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
}

function formatDate(ms: number): string {
  if (!ms) return '';
  try {
    return new Date(ms).toLocaleString();
  } catch {
    return '';
  }
}

export default function BackupScreen() {
  const router = useRouter();
  const db = useSQLiteContext();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();

  const [busy, setBusy] = useState<Busy>('none');
  const [encrypt, setEncrypt] = useState(true);
  const [password, setPassword] = useState('');
  const [mode, setMode] = useState<RestoreMode>('merge');
  const [backups, setBackups] = useState<BackupEntry[]>([]);
  const [status, setStatus] = useState<string | null>(null);

  // Refresh on focus, not on mount: an export or restore performed here adds
  // files, and coming back from the share sheet should show them.
  useFocusEffect(
    useCallback(() => {
      let active = true;
      listBackups().then((list) => {
        if (active) {
          setBackups(list);
        }
      });
      return () => {
        active = false;
      };
    }, []),
  );

  /**
   * Turns a BackupError code into a translated sentence.
   *
   * `defaultValue` is the point: i18next is configured with
   * `missingKeyNoValueFallbackToKey`, so a `t()` call for an unknown key would
   * otherwise return a humanised version of the KEY rather than the caller's
   * fallback -- hiding the real message. Passing the original text as the
   * default means an unrecognised code still explains itself.
   */
  function describeError(error: unknown): string {
    if (error instanceof BackupError) {
      return t(`backup.errors.${error.code}`, {
        defaultValue: error.message,
      });
    }
    return error instanceof Error ? error.message : t('backup.errors.unknown');
  }

  async function onExport() {
    if (encrypt && password.length === 0) {
      Alert.alert(
        t('backup.password.title'),
        t('backup.errors.empty_password'),
      );
      return;
    }
    setBusy('export');
    setStatus(t('backup.status.exporting'));
    try {
      // PBKDF2 at 600k iterations is CPU-bound for a few seconds, so hand the
      // UI a frame to paint the spinner before the main thread locks up.
      await new Promise((resolve) => setTimeout(resolve, 50));

      const result = await exportBackup(db, {
        encrypt,
        password: encrypt ? password : undefined,
      });

      // Native opens the share sheet; the browser gets a download. When neither
      // is possible the file is still stored, and say so rather than implying a
      // share happened.
      const shared = await shareBackup({
        uri: result.uri,
        name: fileNameFromUri(result.uri),
      });
      setStatus(
        shared
          ? t('backup.status.exported', { size: formatBytes(result.sizeBytes) })
          : t('backup.status.exportedSaved', {
              size: formatBytes(result.sizeBytes),
              name: fileNameFromUri(result.uri),
            }),
      );
      setPassword('');
    } catch (error) {
      Alert.alert(t('backup.export.title'), describeError(error));
    } finally {
      setBusy('none');
    }
  }

  async function onImport() {
    const uri = await pickBackupFile();
    if (!uri) return;
    setBusy('import');
    setStatus(t('backup.status.importing'));
    try {
      await new Promise((resolve) => setTimeout(resolve, 50));

      const outcome = await restoreBackup(db, uri, {
        mode,
        password: password.length > 0 ? password : undefined,
      });

      setStatus(
        t('backup.status.imported', {
          inserted: Object.values(outcome.inserted).reduce((a, b) => a + b, 0),
          skipped: Object.values(outcome.skipped).reduce((a, b) => a + b, 0),
        }),
      );

      const warnings = outcome.warnings.filter(
        (w) => w.code !== 'missing_column' && w.code !== 'warnings_truncated',
      );
      if (warnings.length > 0) {
        Alert.alert(
          t('backup.import.title'),
          [
            warnings[0].message,
            warnings.length > 1
              ? t('backup.status.moreWarnings', { count: warnings.length - 1 })
              : '',
          ]
            .filter(Boolean)
            .join('\n\n'),
        );
      }
      setPassword('');
    } catch (error) {
      Alert.alert(t('backup.import.title'), describeError(error));
    } finally {
      setBusy('none');
    }
  }

  async function onShare(entry: BackupEntry) {
    try {
      const shared = await shareBackup(entry);
      if (!shared) {
        Alert.alert(
          t('backup.saved.title'),
          t('backup.errors.share_unavailable'),
        );
      }
    } catch (error) {
      Alert.alert(t('backup.saved.title'), describeError(error));
    }
  }

  const working = busy !== 'none';

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        <Text className="font-sans-bold text-2xl text-foreground">
          {t('backup.title')}
        </Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.close')}
          onPress={() => router.back()}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
        >
          <Ionicons name="close" size={22} color={palette.foreground} />
        </Pressable>
      </View>

      <ScrollView contentContainerClassName="gap-5 p-4 pb-16">
        <Text className="px-2 font-sans text-sm text-foreground-muted">
          {t('backup.subtitle')}
        </Text>

        <Section title={t('backup.export.title')}>
          <View className="flex-row gap-2">
            <Choice
              value={encrypt ? 'encrypted' : 'plain'}
              option={{
                value: 'encrypted',
                label: t('backup.export.encrypted'),
              }}
              onSelect={() => setEncrypt(true)}
            />
            <Choice
              value={encrypt ? 'encrypted' : 'plain'}
              option={{ value: 'plain', label: t('backup.export.plain') }}
              onSelect={() => setEncrypt(false)}
            />
          </View>

          {encrypt ? (
            <TextInput
              value={password}
              onChangeText={setPassword}
              secureTextEntry
              autoCapitalize="none"
              autoCorrect={false}
              textContentType="password"
              placeholder={t('backup.password.placeholder')}
              placeholderTextColor={palette.foregroundMuted}
              accessibilityLabel={t('backup.password.label')}
              className="rounded-2xl border border-border bg-background px-4 py-3 font-sans text-foreground"
            />
          ) : null}

          <Text className="font-sans text-xs text-foreground-muted">
            {encrypt
              ? t('backup.export.encryptedHint')
              : t('backup.export.plainHint')}
          </Text>

          <PrimaryButton
            icon="cloud-upload-outline"
            label={t('backup.export.action')}
            onPress={onExport}
            loading={busy === 'export'}
            disabled={working}
          />
        </Section>

        <Section title={t('backup.import.title')}>
          <View className="flex-row gap-2">
            <Choice
              value={mode}
              option={{
                value: 'merge',
                label: t('backup.import.merge'),
                hint: t('backup.import.mergeHint'),
              }}
              onSelect={setMode}
            />
            <Choice
              value={mode}
              option={{
                value: 'replace',
                label: t('backup.import.replace'),
                hint: t('backup.import.replaceHint'),
              }}
              onSelect={setMode}
            />
          </View>

          <TextInput
            value={password}
            onChangeText={setPassword}
            secureTextEntry
            autoCapitalize="none"
            autoCorrect={false}
            placeholder={t('backup.password.importPlaceholder')}
            placeholderTextColor={palette.foregroundMuted}
            accessibilityLabel={t('backup.password.importLabel')}
            className="rounded-2xl border border-border bg-background px-4 py-3 font-sans text-foreground"
          />

          {mode === 'replace' ? (
            <Text className="font-sans text-xs text-danger">
              {t('backup.import.replaceWarning')}
            </Text>
          ) : null}

          <PrimaryButton
            icon="cloud-download-outline"
            label={t('backup.import.action')}
            onPress={onImport}
            loading={busy === 'import'}
            disabled={working}
          />
        </Section>

        {status ? (
          <View className="flex-row items-start gap-2 rounded-2xl bg-background-elevated px-4 py-3">
            <Ionicons
              name="information-circle-outline"
              size={16}
              color={palette.foregroundMuted}
            />
            <Text className="flex-1 font-sans text-sm text-foreground-muted">
              {status}
            </Text>
          </View>
        ) : null}

        {backups.length > 0 ? (
          <Section title={t('backup.saved.title')}>
            {backups.map((entry) => (
              <Pressable
                key={entry.uri}
                accessibilityRole="button"
                onPress={() => onShare(entry)}
                className="flex-row items-center gap-3 rounded-2xl px-1 py-2 active:opacity-70"
              >
                <View className="h-10 w-10 items-center justify-center rounded-xl bg-background-elevated">
                  <Ionicons
                    name="document-text"
                    size={18}
                    color={palette.brand}
                  />
                </View>
                <View className="flex-1">
                  <Text
                    numberOfLines={1}
                    className="font-sans-medium text-foreground"
                  >
                    {entry.name}
                  </Text>
                  <Text className="font-sans text-xs text-foreground-muted">
                    {[
                      formatDate(entry.modifiedAt),
                      formatBytes(entry.sizeBytes),
                    ]
                      .filter(Boolean)
                      .join(' · ')}
                  </Text>
                </View>
                <Ionicons
                  name="share-outline"
                  size={18}
                  color={palette.foregroundMuted}
                />
              </Pressable>
            ))}
          </Section>
        ) : null}
      </ScrollView>
    </SafeAreaView>
  );
}
