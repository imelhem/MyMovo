import { useCallback, useState } from 'react';
import { Modal, Pressable, Text, View } from 'react-native';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useReducedMotion } from '@/hooks/useReducedMotion';
import { ThemeScope } from '@/components/theme-scope';
import { CheckIcon } from '@/components/safety-checks-panel';
import { useAppTheme } from '@/context/settings';
import { useSession } from '@/context/session';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import {
  completeSafetyCheck,
  dueSafetyPrompt,
  snoozeSafetyPrompt,
  type SafetyCheckPlan,
} from '@/db/safetyChecks';

// One prompt across dashboard visits and vehicle switches in this app session.
let promptedThisSession = false;
export function SafetyCheckPopup({
  vehicleId,
  enabled,
}: {
  vehicleId: number | null;
  enabled: boolean;
}) {
  const db = useSQLiteContext();
  const reducedMotion = useReducedMotion();
  const router = useRouter();
  const { palette } = useAppTheme();
  const { can } = useSession();
  const { t } = useAppTranslation();
  const [plan, setPlan] = useState<SafetyCheckPlan | null>(null);
  const [busy, setBusy] = useState(false);
  const [failed, setFailed] = useState(false);
  useFocusEffect(
    useCallback(() => {
      let active = true;
      if (enabled && vehicleId != null && can('edit') && !promptedThisSession) {
        void dueSafetyPrompt(db, vehicleId)
          .then((next) => {
            if (active && next && !promptedThisSession) {
              promptedThisSession = true;
              setPlan(next);
            }
          })
          .catch(() => {});
      }
      return () => {
        active = false;
      };
    }, [db, vehicleId, enabled, can]),
  );
  async function act(action: 'checked' | 'later' | 'settings') {
    if (!plan || busy) return;
    setBusy(true);
    setFailed(false);
    try {
      if (action === 'checked' && plan.reminderId != null)
        await completeSafetyCheck(db, plan.reminderId);
      else await snoozeSafetyPrompt(db, plan.id);
      setPlan(null);
      if (action === 'settings')
        router.push({
          pathname: '/safety-checks',
          params: { vehicleId: String(plan.vehicleId) },
        });
    } catch {
      setFailed(true);
    } finally {
      setBusy(false);
    }
  }
  return (
    <Modal
      visible={plan != null}
      transparent
      animationType={reducedMotion ? 'none' : 'fade'}
      onRequestClose={() => void act('later')}
    >
      <ThemeScope className="flex-1">
        <View className="flex-1 items-center justify-center bg-black/50 px-6">
          <View
            style={{ width: '100%', maxWidth: 420 }}
            className="gap-5 rounded-3xl border border-border bg-card p-6"
          >
            {plan && (
              <>
                <View className="items-center">
                  <CheckIcon kind={plan.kind} color={palette.brand} />
                </View>
                <Text
                  accessibilityRole="header"
                  className="text-center font-sans-bold text-xl text-foreground"
                >
                  {t(`maintenance.safety.${plan.kind}`)}
                </Text>
                <Text className="text-center font-sans text-base text-foreground-muted">
                  {t(`maintenance.safety.prompt_${plan.kind}`)}
                </Text>
                {failed && (
                  <Text className="font-sans text-danger">
                    {t('common.listSelect.saveFailed')}
                  </Text>
                )}
                <Pressable
                  accessibilityRole="button"
                  disabled={busy}
                  onPress={() => void act('checked')}
                  className="items-center rounded-2xl bg-brand py-4"
                >
                  <Text className="font-sans-semibold text-base text-on-brand">
                    {t('maintenance.safety.checked')}
                  </Text>
                </Pressable>
                <View className="flex-row gap-3">
                  <Pressable
                    accessibilityRole="button"
                    disabled={busy}
                    onPress={() => void act('settings')}
                    className="min-h-12 flex-1 items-center justify-center rounded-2xl border border-border bg-background-elevated px-2 py-3"
                  >
                    <Text className="text-center font-sans-medium text-brand">
                      {t('settings.title')}
                    </Text>
                  </Pressable>
                  <Pressable
                    accessibilityRole="button"
                    disabled={busy}
                    onPress={() => void act('later')}
                    className="min-h-12 flex-1 items-center justify-center rounded-2xl border border-border bg-background-elevated px-2 py-3"
                  >
                    <Text className="text-center font-sans-medium text-foreground">
                      {t('maintenance.safety.later')}
                    </Text>
                  </Pressable>
                </View>
              </>
            )}
          </View>
        </View>
      </ThemeScope>
    </Modal>
  );
}
