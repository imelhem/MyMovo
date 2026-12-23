import {
  AttachmentField,
  parseAttachments,
} from '@/components/attachment-field';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useState } from 'react';
import { Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import {
  getChecklistRunById,
  isChecklistComplete,
  setChecklistRunItemChecked,
  type ChecklistRun,
} from '@/db/checklists';

/**
 * Sub-menu for one checklist run: every item is a checkbox the user taps to
 * apply the check. Reached from the dashboard's pending checklist card.
 */
export default function ChecklistRunScreen() {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{ runId?: string }>();
  const runId = params.runId != null ? Number(params.runId) : null;
  const [run, setRun] = useState<ChecklistRun | null>(null);
  // No run id means there is nothing to load, so start out not loading.
  const [loading, setLoading] = useState(runId != null);

  const done = run?.items.filter((i) => i.checked).length ?? 0;
  const total = run?.items.length ?? 0;
  const complete = run != null && isChecklistComplete(run);

  useEffect(() => {
    if (runId == null) {
      return;
    }
    let active = true;
    (async () => {
      const found = await getChecklistRunById(db, runId);
      if (active) {
        setRun(found);
        setLoading(false);
      }
    })();
    return () => {
      active = false;
    };
  }, [db, runId]);

  async function toggleItem(itemId: number, checked: boolean) {
    await setChecklistRunItemChecked(db, itemId, !checked);
    setRun((prev) =>
      prev == null
        ? prev
        : {
            ...prev,
            items: prev.items.map((item) =>
              item.id !== itemId ? item : { ...item, checked: !checked },
            ),
          },
    );
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="flex-row items-center gap-3 px-4 pb-2 pt-4">
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.back')}
          onPress={() =>
            router.canGoBack() ? router.back() : router.replace('/')
          }
          hitSlop={8}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
        >
          <Ionicons name="chevron-back" size={22} color={palette.foreground} />
        </Pressable>
        <View className="min-w-0 flex-1">
          <Text
            className="font-sans-bold text-xl text-foreground"
            numberOfLines={1}
          >
            {run?.templateName ?? t('maintenance.timeline.checklist')}
          </Text>
          {run ? (
            <Text className="font-mono text-xs text-foreground-muted">
              {run.date}
              {run.time ? ` · ${run.time}` : ''}
            </Text>
          ) : null}
        </View>
      </View>

      {loading ? (
        <View className="flex-1 items-center justify-center">
          <Text className="font-sans text-sm text-foreground-muted">
            {t('common.loading')}
          </Text>
        </View>
      ) : run == null ? (
        <View className="flex-1 items-center justify-center px-8">
          <Text className="text-center font-sans text-sm text-foreground-muted">
            {t('maintenance.checklists.nothingPending')}
          </Text>
        </View>
      ) : (
        <ScrollView
          contentContainerStyle={{ padding: 16, paddingBottom: 40, gap: 12 }}
        >
          <View
            className={`flex-row items-center gap-3 rounded-2xl border p-4 ${
              complete ? 'border-teal/40 bg-teal/10' : 'border-border bg-card'
            }`}
          >
            <View
              className={`h-11 w-11 items-center justify-center rounded-full ${
                complete ? 'bg-teal/20' : 'bg-brand/15'
              }`}
            >
              <Ionicons
                name={complete ? 'checkmark-done' : 'checkbox'}
                size={20}
                color={complete ? palette.teal : palette.brand}
              />
            </View>
            <View className="flex-1 gap-0.5">
              <Text className="font-sans-semibold text-base text-foreground">
                {t('maintenance.checklists.runProgress', { done, total })}
              </Text>
              <View className="mt-1.5 h-1.5 overflow-hidden rounded-full bg-background-elevated">
                <View
                  className="h-full rounded-full bg-teal"
                  style={{
                    width: `${total > 0 ? Math.max((done / total) * 100, 2) : 0}%`,
                  }}
                />
              </View>
            </View>
            {complete ? (
              <Text className="font-sans-semibold text-sm text-teal">
                {t('maintenance.checklists.allDone')}
              </Text>
            ) : null}
          </View>

          <View className="gap-1 overflow-hidden rounded-2xl border border-border bg-card">
            {run.items.map((item, index) => (
              <Pressable
                key={item.id}
                accessibilityRole="checkbox"
                accessibilityLabel={item.label}
                accessibilityState={{ checked: item.checked }}
                onPress={() => void toggleItem(item.id, item.checked)}
                className={`flex-row items-center gap-3 px-4 py-3.5 active:opacity-70 ${
                  index > 0 ? 'border-t border-border' : ''
                }`}
              >
                <Ionicons
                  name={item.checked ? 'checkmark-circle' : 'ellipse-outline'}
                  size={22}
                  color={item.checked ? palette.teal : palette.foregroundMuted}
                />
                <Text
                  className={`flex-1 font-sans text-base ${
                    item.checked
                      ? 'text-foreground-muted line-through'
                      : 'text-foreground'
                  }`}
                >
                  {item.label}
                </Text>
              </Pressable>
            ))}
          </View>

          {run.notes ? (
            <Text className="px-1 font-sans text-sm text-foreground-muted">
              {run.notes}
            </Text>
          ) : null}
          {run?.attachments ? (
            <AttachmentField
              value={parseAttachments(run.attachments)}
              readOnly
            />
          ) : null}
        </ScrollView>
      )}
    </SafeAreaView>
  );
}
