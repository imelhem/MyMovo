import MaterialCommunityIcons from '@expo/vector-icons/MaterialCommunityIcons';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useEffect, useState } from 'react';
import {
  Animated,
  Easing,
  Modal,
  Platform,
  Pressable,
  Text,
  TextInput,
  View,
} from 'react-native';
import { useSQLiteContext } from 'expo-sqlite';
import { ThemeScope } from '@/components/theme-scope';
import { useAppTheme } from '@/context/settings';
import { useReducedMotion } from '@/hooks/useReducedMotion';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import {
  configureSafetyCheck,
  pauseSafetyCheck,
  type SafetyCheckPlan,
  type SafetyKind,
} from '@/db/safetyChecks';

const ICONS = {
  adblue: 'water-check',
  tires: 'car-tire-alert',
  washer: 'car-windshield',
  brakes: 'car-brake-alert',
} as const;
export function CheckIcon({
  kind,
  color,
}: {
  kind: SafetyKind;
  color: string;
}) {
  const [progress] = useState(() => new Animated.Value(0));
  const reducedMotion = useReducedMotion();
  useEffect(() => {
    if (reducedMotion) {
      progress.setValue(0);
      return;
    }
    const animation = Animated.loop(
      Animated.sequence([
        Animated.timing(progress, {
          toValue: 1,
          duration: 1600,
          easing: Easing.inOut(Easing.ease),
          useNativeDriver: Platform.OS !== 'web',
        }),
        Animated.timing(progress, {
          toValue: 0,
          duration: 1600,
          easing: Easing.inOut(Easing.ease),
          useNativeDriver: Platform.OS !== 'web',
        }),
      ]),
    );
    animation.start();
    return () => animation.stop();
  }, [progress, reducedMotion]);
  return (
    <View
      className="h-12 w-12 items-center justify-center rounded-xl"
      style={{ backgroundColor: `${color}20` }}
    >
      <Animated.View
        style={{
          transform: [
            {
              scale: progress.interpolate({
                inputRange: [0, 1],
                outputRange: [1, 1.1],
              }),
            },
            {
              rotate: progress.interpolate({
                inputRange: [0, 1],
                outputRange:
                  kind === 'washer'
                    ? ['-7deg', '7deg']
                    : kind === 'tires'
                      ? ['-12deg', '12deg']
                      : ['0deg', '0deg'],
              }),
            },
          ],
        }}
      >
        <MaterialCommunityIcons name={ICONS[kind]} size={29} color={color} />
      </Animated.View>
    </View>
  );
}
export function SafetyChecksPanel({
  plans,
  onChanged,
  onLog,
  canEdit,
}: {
  plans: SafetyCheckPlan[];
  onChanged: () => Promise<void>;
  onLog: (id: number) => void;
  canEdit: boolean;
}) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const [editing, setEditing] = useState<SafetyCheckPlan | null>(null);
  const [logs, setLogs] = useState('');
  const [days, setDays] = useState('');
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState(false);
  if (!plans.length) return null;
  async function save() {
    if (!editing || saving) return;
    setSaving(true);
    setError(false);
    try {
      await configureSafetyCheck(db, editing.id, Number(logs), Number(days));
      await onChanged();
      setEditing(null);
    } catch {
      setError(true);
    } finally {
      setSaving(false);
    }
  }
  return (
    <View className="gap-3">
      <View className="flex-row items-center gap-2">
        <Ionicons
          name="shield-checkmark-outline"
          size={18}
          color={palette.brand}
        />
        <Text className="font-sans-semibold text-base text-foreground">
          {t('maintenance.safety.title')}
        </Text>
      </View>
      <Text className="font-sans text-xs text-foreground-muted">
        {t('maintenance.safety.subtitle')}
      </Text>
      {plans.map((plan) => {
        const color =
          plan.due && plan.enabled
            ? palette.amber
            : plan.kind === 'brakes'
              ? palette.live
              : palette.brand;
        const remaining = Math.max(0, plan.logInterval - plan.logsSinceCheck);
        return (
          <View
            key={plan.id}
            className="gap-3 rounded-xl border border-border bg-card p-3"
          >
            <View className="items-center gap-3">
              <CheckIcon kind={plan.kind} color={color} />
              <View className="flex-1 gap-1">
                <Text className="font-sans-semibold text-sm text-foreground">
                  {t(`maintenance.safety.${plan.kind}`)}
                </Text>
                <Text className="font-mono text-[11px] text-foreground-muted">
                  {t('maintenance.safety.interval', {
                    logs: plan.logInterval,
                    days: plan.dayInterval,
                  })}
                </Text>
              </View>
              {canEdit ? (
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={t('maintenance.safety.configure', {
                    name: t(`maintenance.safety.${plan.kind}`),
                  })}
                  onPress={() => {
                    setEditing(plan);
                    setLogs(String(plan.logInterval));
                    setDays(String(plan.dayInterval));
                    setError(false);
                  }}
                  className="h-11 w-11 items-center justify-center rounded-lg bg-background-elevated"
                >
                  <Ionicons
                    name="options-outline"
                    size={19}
                    color={palette.foregroundMuted}
                  />
                </Pressable>
              ) : null}
            </View>
            <View className="h-1.5 overflow-hidden rounded-full bg-background-elevated">
              <View
                style={{
                  height: '100%',
                  width: `${Math.min(100, (plan.logsSinceCheck / plan.logInterval) * 100)}%`,
                  backgroundColor: color,
                }}
              />
            </View>
            <View className="flex-row items-center justify-between gap-2">
              <Text className="flex-1 font-mono text-[11px]" style={{ color }}>
                {!plan.enabled
                  ? t('maintenance.safety.paused')
                  : plan.due
                    ? t('maintenance.safety.due')
                    : t('maintenance.safety.remaining', {
                        count: remaining,
                        date: plan.dueDate,
                      })}
              </Text>
              {canEdit && plan.enabled && plan.reminderId != null ? (
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={`${t('maintenance.safety.checked')}: ${t(`maintenance.safety.${plan.kind}`)}`}
                  onPress={() => onLog(plan.reminderId!)}
                  className="min-h-11 items-center justify-center rounded-lg bg-brand px-3"
                >
                  <Text className="font-sans-semibold text-xs text-on-brand">
                    {t('maintenance.safety.checked')}
                  </Text>
                </Pressable>
              ) : null}
            </View>
          </View>
        );
      })}
      <Text className="font-sans text-[11px] leading-4 text-foreground-muted">
        {t('maintenance.safety.guidance')}
      </Text>
      {editing ? (
        <Modal
          transparent
          visible
          animationType="fade"
          onRequestClose={() => setEditing(null)}
        >
          <ThemeScope className="flex-1 items-center justify-center bg-black/60 px-5">
            <View className="w-full max-w-[480px] gap-4 rounded-2xl border border-border bg-card p-5">
              <Text className="font-sans-semibold text-lg text-foreground">
                {t(`maintenance.safety.${editing.kind}`)}
              </Text>
              <Text className="font-sans text-sm text-foreground-muted">
                {t('maintenance.safety.first')}
              </Text>
              <Text className="font-sans text-sm text-foreground">
                {t('maintenance.safety.logsLabel')}
              </Text>
              <TextInput
                accessibilityLabel={t('maintenance.safety.logsLabel')}
                value={logs}
                onChangeText={setLogs}
                keyboardType="number-pad"
                className="min-h-12 rounded-xl border border-border bg-background px-4 font-mono text-base text-foreground"
              />
              <Text className="font-sans text-sm text-foreground">
                {t('maintenance.safety.daysLabel')}
              </Text>
              <TextInput
                accessibilityLabel={t('maintenance.safety.daysLabel')}
                value={days}
                onChangeText={setDays}
                keyboardType="number-pad"
                className="min-h-12 rounded-xl border border-border bg-background px-4 font-mono text-base text-foreground"
              />
              {error ? (
                <Text
                  accessibilityRole="alert"
                  className="font-sans text-sm text-danger"
                >
                  {t('maintenance.safety.invalid')}
                </Text>
              ) : null}
              {editing.enabled ? (
                <Pressable
                  accessibilityRole="button"
                  disabled={saving}
                  onPress={() => {
                    setSaving(true);
                    void pauseSafetyCheck(db, editing.id)
                      .then(onChanged)
                      .then(() => setEditing(null))
                      .catch(() => setError(true))
                      .finally(() => setSaving(false));
                  }}
                  className="min-h-11 items-center justify-center"
                >
                  <Text className="font-sans text-sm text-foreground-muted">
                    {t('maintenance.safety.pause')}
                  </Text>
                </Pressable>
              ) : null}
              <View className="flex-row gap-3">
                <Pressable
                  accessibilityRole="button"
                  onPress={() => setEditing(null)}
                  className="min-h-12 flex-1 items-center justify-center rounded-xl bg-background-elevated"
                >
                  <Text className="font-sans-semibold text-foreground">
                    {t('common.cancel')}
                  </Text>
                </Pressable>
                <Pressable
                  accessibilityRole="button"
                  disabled={saving}
                  onPress={() => void save()}
                  className="min-h-12 flex-1 items-center justify-center rounded-xl bg-brand"
                >
                  <Text className="font-sans-semibold text-on-brand">
                    {t('common.save')}
                  </Text>
                </Pressable>
              </View>
            </View>
          </ThemeScope>
        </Modal>
      ) : null}
    </View>
  );
}
