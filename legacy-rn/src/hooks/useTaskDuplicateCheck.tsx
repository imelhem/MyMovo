import { useState } from 'react';
import { Modal, Pressable, Text, View } from 'react-native';
import { useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { ThemeScope } from '@/components/theme-scope';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { findTaskDuplicate } from '@/db/taskDuplicates';
type Match = NonNullable<Awaited<ReturnType<typeof findTaskDuplicate>>>;
export function useTaskDuplicateCheck() {
  const db = useSQLiteContext();
  const router = useRouter();
  const { t } = useAppTranslation();
  const [pending, setPending] = useState<{
    title: string;
    existing: Match;
    resolve: (value: boolean) => void;
  } | null>(null);
  function finish(action: 'cancel' | 'open' | 'create') {
    if (!pending) return;
    pending.resolve(action === 'create');
    setPending(null);
    if (action === 'open') router.replace(pending.existing);
  }
  async function checkDuplicate(vehicleId: number, title: string) {
    const existing = await findTaskDuplicate(db, vehicleId, title);
    if (!existing) return true;
    return new Promise<boolean>((resolve) =>
      setPending({ title, existing, resolve }),
    );
  }
  const duplicateDialog = (
    <Modal
      visible={pending != null}
      transparent
      animationType="fade"
      onRequestClose={() => finish('cancel')}
    >
      <ThemeScope className="flex-1 items-center justify-center bg-black/50 px-6">
        <View
          style={{ width: '100%', maxWidth: 420 }}
          className="gap-4 rounded-3xl border border-border bg-card p-6"
        >
          <Text className="font-sans-bold text-lg text-foreground">
            {t('maintenance.unified.duplicateTitle')}
          </Text>
          <Text className="font-sans text-foreground-muted">
            {t('maintenance.unified.duplicateMessage', {
              name: pending?.title ?? '',
            })}
          </Text>
          {(['open', 'create', 'cancel'] as const).map((action) => (
            <Pressable
              key={action}
              accessibilityRole="button"
              onPress={() => finish(action)}
              className={
                action === 'open'
                  ? 'items-center rounded-xl bg-brand py-3'
                  : 'items-center rounded-xl border border-border py-3'
              }
            >
              <Text
                className={
                  action === 'open'
                    ? 'font-sans-semibold text-on-brand'
                    : 'font-sans-semibold text-foreground'
                }
              >
                {t(
                  action === 'open'
                    ? 'maintenance.unified.openExisting'
                    : action === 'create'
                      ? 'maintenance.unified.createAnyway'
                      : 'common.cancel',
                )}
              </Text>
            </Pressable>
          ))}
        </View>
      </ThemeScope>
    </Modal>
  );
  return { checkDuplicate, duplicateDialog };
}
