import { BrandText as Text } from '@/components/brand-text';
import { useSession } from '@/context/session';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useFocusEffect, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useState } from 'react';
import {
  ActivityIndicator,
  Alert,
  Pressable,
  ScrollView,
  TextInput,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import { SwipeableRow } from '@/components/swipeable-row';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import {
  addChecklistTemplateItem,
  createChecklistTemplate,
  deleteChecklistRun,
  deleteChecklistTemplate,
  deleteChecklistTemplateItem,
  getChecklistRuns,
  getChecklistTemplateItems,
  getChecklistTemplates,
  isChecklistComplete,
  setChecklistRunItemChecked,
  type ChecklistRun,
  type ChecklistTemplate,
  type ChecklistTemplateItem,
} from '@/db/checklists';
import { getLastVehicleId, setLastVehicleId } from '@/db/settings';
import { getPrimaryVehicle, getVehicles, type Vehicle } from '@/db/vehicles';
import { ScreenHeader } from '@/components/screen-header';
import { appVersionLabel } from '@/utils/app-version';

function RunRow({
  run,
  open,
  onToggleOpen,
  onToggleItem,
  onDelete,
}: {
  run: ChecklistRun;
  open: boolean;
  onToggleOpen: () => void;
  onToggleItem: (itemId: number, checked: boolean) => void;
  onDelete: () => void;
}) {
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
  const done = run.items.filter((i) => i.checked).length;
  return (
    <SwipeableRow onDelete={onDelete}>
      <View className="overflow-hidden rounded-2xl border border-border bg-card">
        <Pressable
          accessibilityRole="button"
          onPress={onToggleOpen}
          className="flex-row items-center gap-3 p-4 active:opacity-80"
        >
          <View className="h-11 w-11 items-center justify-center rounded-full bg-teal/15">
            <Ionicons name="checkbox" size={20} color={palette.teal} />
          </View>
          <View className="flex-1 gap-0.5">
            <Text
              className="font-sans-semibold text-base text-foreground"
              numberOfLines={1}
            >
              {run.templateName ?? t('maintenance.timeline.checklist')}
            </Text>
            <Text className="font-mono text-xs text-foreground-muted">
              {run.date}
              {run.time ? ` · ${run.time}` : ''} ·{' '}
              {t('maintenance.checklists.runProgress', {
                done,
                total: run.items.length,
              })}
            </Text>
          </View>
          <Ionicons
            name={isRTL ? 'chevron-back' : 'chevron-forward'}
            size={20}
            color={palette.foregroundMuted}
          />
        </Pressable>
        {open ? (
          <View className="gap-1 border-t border-border px-4 py-3">
            {run.items.map((item) => (
              <Pressable
                key={item.id}
                accessibilityRole="checkbox"
                accessibilityState={{ checked: item.checked }}
                onPress={() => onToggleItem(item.id, item.checked)}
                className="flex-row items-center gap-2 py-1.5 active:opacity-70"
              >
                <Ionicons
                  name={item.checked ? 'checkmark-circle' : 'ellipse-outline'}
                  size={20}
                  color={item.checked ? palette.teal : palette.foregroundMuted}
                />
                <Text
                  className={`flex-1 font-sans text-sm ${
                    item.checked
                      ? 'text-foreground-muted line-through'
                      : 'text-foreground'
                  }`}
                >
                  {item.label}
                </Text>
              </Pressable>
            ))}
            {run.notes ? (
              <Text className="pt-1 font-sans text-sm text-foreground-muted">
                {run.notes}
              </Text>
            ) : null}
          </View>
        ) : null}
      </View>
    </SwipeableRow>
  );
}

export default function ChecklistsScreen() {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const router = useRouter();
  const { can } = useSession();
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [templates, setTemplates] = useState<ChecklistTemplate[]>([]);
  const [templateItems, setTemplateItems] = useState<
    Record<number, ChecklistTemplateItem[]>
  >({});
  const [expandedTemplate, setExpandedTemplate] = useState<number | null>(null);
  const [expandedRun, setExpandedRun] = useState<number | null>(null);
  const [newTemplate, setNewTemplate] = useState('');
  const [newItem, setNewItem] = useState('');
  const [runs, setRuns] = useState<ChecklistRun[]>([]);
  const [loading, setLoading] = useState(true);

  const refreshTemplates = useCallback(async () => {
    const list = await getChecklistTemplates(db);
    setTemplates(list);
    const items: Record<number, ChecklistTemplateItem[]> = {};
    for (const tpl of list) {
      items[tpl.id] = await getChecklistTemplateItems(db, tpl.id);
    }
    setTemplateItems(items);
  }, [db]);

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        const list = await getVehicles(db);
        if (!active) return;
        setVehicles(list);
        const lastId = await getLastVehicleId(db);
        const resolved =
          (lastId != null ? list.find((v) => v.id === lastId)?.id : null) ??
          list[0]?.id ??
          (await getPrimaryVehicle(db))?.id ??
          null;
        if (!active) return;
        setSelectedId(resolved);
        await refreshTemplates();
        if (!active) return;
        setLoading(false);
      }
      load();
      return () => {
        active = false;
      };
    }, [db, refreshTemplates]),
  );

  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        if (selectedId == null) return;
        const list = await getChecklistRuns(db, selectedId);
        if (active) {
          setRuns(list);
        }
      }
      load();
      return () => {
        active = false;
      };
    }, [db, selectedId]),
  );

  function handleSelectVehicle(id: number) {
    setSelectedId(id);
    void setLastVehicleId(db, id);
  }

  async function handleAddTemplate() {
    const clean = newTemplate.trim();
    if (clean === '') {
      return;
    }
    await createChecklistTemplate(db, clean);
    setNewTemplate('');
    await refreshTemplates();
  }

  function confirmDeleteTemplate(tpl: ChecklistTemplate) {
    Alert.alert(
      t('common.dialog.deleteChecklistTitle'),
      t('common.dialog.deleteChecklistMessage', { name: tpl.name }),
      [
        { text: t('common.cancel'), style: 'cancel' },
        {
          text: t('common.delete'),
          style: 'destructive',
          onPress: () =>
            deleteChecklistTemplate(db, tpl.id).then(() => refreshTemplates()),
        },
      ],
    );
  }

  async function handleAddItem(templateId: number) {
    const clean = newItem.trim();
    if (clean === '') {
      return;
    }
    await addChecklistTemplateItem(db, templateId, clean);
    setNewItem('');
    const items = await getChecklistTemplateItems(db, templateId);
    setTemplateItems((prev) => ({ ...prev, [templateId]: items }));
    await refreshTemplates();
  }

  async function handleDeleteItem(templateId: number, itemId: number) {
    await deleteChecklistTemplateItem(db, itemId);
    await refreshTemplates();
  }

  async function handleDeleteRun(run: ChecklistRun) {
    await deleteChecklistRun(db, run.id);
    setRuns((prev) => prev.filter((r) => r.id !== run.id));
  }

  const pendingRuns = runs.filter((run) => !isChecklistComplete(run));
  const completedRuns = runs.filter((run) => isChecklistComplete(run));

  async function handleToggleRunItem(
    runId: number,
    itemId: number,
    checked: boolean,
  ) {
    await setChecklistRunItemChecked(db, itemId, !checked);
    setRuns((prev) =>
      prev.map((run) =>
        run.id !== runId
          ? run
          : {
              ...run,
              items: run.items.map((item) =>
                item.id !== itemId ? item : { ...item, checked: !checked },
              ),
            },
      ),
    );
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="px-4">
        <ScreenHeader
          title={t('maintenance.checklists.title')}
          backTo="/settings"
        />
      </View>

      {loading ? (
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      ) : (
        <ScrollView
          contentContainerStyle={{ padding: 16, paddingBottom: 24, gap: 16 }}
        >
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {t('maintenance.checklists.vehicle')}
            </Text>
            <VehicleDropdown
              vehicles={vehicles}
              selectedId={selectedId}
              onSelect={handleSelectVehicle}
            />
          </View>

          <View className="gap-2">
            <Text className="font-sans-semibold text-lg text-foreground">
              {t('maintenance.checklists.pending', {
                count: pendingRuns.length,
              })}
            </Text>
            {pendingRuns.length === 0 ? (
              <View className="items-center gap-2 rounded-2xl border border-border bg-card px-8 py-10">
                <Ionicons
                  name="checkbox-outline"
                  size={36}
                  color={palette.foregroundMuted}
                />
                <Text className="text-center font-sans text-sm text-foreground-muted">
                  {t('maintenance.checklists.nothingPending')}
                </Text>
              </View>
            ) : (
              pendingRuns.map((run) => (
                <RunRow
                  key={run.id}
                  run={run}
                  open={expandedRun === run.id}
                  onToggleOpen={() =>
                    setExpandedRun(expandedRun === run.id ? null : run.id)
                  }
                  onToggleItem={(itemId, checked) =>
                    handleToggleRunItem(run.id, itemId, checked)
                  }
                  onDelete={() => handleDeleteRun(run)}
                />
              ))
            )}
          </View>

          {completedRuns.length > 0 ? (
            <View className="gap-2">
              <Text className="font-sans-semibold text-lg text-foreground">
                {t('maintenance.checklists.completed', {
                  count: completedRuns.length,
                })}
              </Text>
              {completedRuns.map((run) => (
                <RunRow
                  key={run.id}
                  run={run}
                  open={expandedRun === run.id}
                  onToggleOpen={() =>
                    setExpandedRun(expandedRun === run.id ? null : run.id)
                  }
                  onToggleItem={(itemId, checked) =>
                    handleToggleRunItem(run.id, itemId, checked)
                  }
                  onDelete={() => handleDeleteRun(run)}
                />
              ))}
            </View>
          ) : null}

          <View className="gap-2">
            <Text className="font-sans-semibold text-lg text-foreground">
              {t('maintenance.checklists.templates')}
            </Text>
            {templates.map((tpl) => {
              const open = expandedTemplate === tpl.id;
              const items = templateItems[tpl.id] ?? [];
              return (
                <View
                  key={tpl.id}
                  className="overflow-hidden rounded-2xl border border-border bg-card"
                >
                  <View className="flex-row items-center gap-2 p-4">
                    <Pressable
                      accessibilityRole="button"
                      onPress={() => setExpandedTemplate(open ? null : tpl.id)}
                      className="flex-1 flex-row items-center gap-2 active:opacity-80"
                    >
                      <Text
                        className="flex-1 font-sans-semibold text-base text-foreground"
                        numberOfLines={1}
                      >
                        {tpl.name}
                      </Text>
                      <Text className="font-mono text-xs text-foreground-muted">
                        {t('maintenance.checklists.itemsCount', {
                          count: tpl.itemCount,
                        })}
                      </Text>
                    </Pressable>
                    <Pressable
                      accessibilityRole="button"
                      accessibilityLabel={t(
                        'maintenance.checklists.deleteTemplate',
                        { name: tpl.name },
                      )}
                      onPress={() => confirmDeleteTemplate(tpl)}
                      hitSlop={8}
                    >
                      <Ionicons
                        name="trash-outline"
                        size={18}
                        color={palette.danger}
                      />
                    </Pressable>
                  </View>
                  {open ? (
                    <View className="gap-2 border-t border-border px-4 py-3">
                      {items.map((item) => (
                        <View
                          key={item.id}
                          className="flex-row items-center gap-2"
                        >
                          <Text className="flex-1 font-sans text-sm text-foreground">
                            {item.label}
                          </Text>
                          <Pressable
                            accessibilityRole="button"
                            accessibilityLabel={t(
                              'maintenance.checklists.removeItem',
                              { label: item.label },
                            )}
                            onPress={() => handleDeleteItem(tpl.id, item.id)}
                            hitSlop={8}
                          >
                            <Ionicons
                              name="close-circle-outline"
                              size={18}
                              color={palette.foregroundMuted}
                            />
                          </Pressable>
                        </View>
                      ))}
                      <View className="flex-row gap-2 pt-1">
                        <TextInput
                          value={expandedTemplate === tpl.id ? newItem : ''}
                          onChangeText={setNewItem}
                          placeholder={t('maintenance.checklists.addItem')}
                          placeholderTextColor={palette.foregroundMuted}
                          returnKeyType="done"
                          onSubmitEditing={() => void handleAddItem(tpl.id)}
                          className="flex-1 rounded-xl border border-border bg-background px-3 py-2.5 font-sans text-sm text-foreground"
                        />
                        <Pressable
                          accessibilityRole="button"
                          accessibilityLabel={t(
                            'maintenance.checklists.addItem',
                          )}
                          onPress={() => void handleAddItem(tpl.id)}
                          className="w-11 items-center justify-center rounded-xl bg-brand active:opacity-90"
                        >
                          <Ionicons
                            name="add"
                            size={20}
                            color={palette.onBrand}
                          />
                        </Pressable>
                      </View>
                    </View>
                  ) : null}
                </View>
              );
            })}
            <View className="flex-row gap-2">
              <TextInput
                value={newTemplate}
                onChangeText={setNewTemplate}
                placeholder={t('maintenance.checklists.newTemplate')}
                placeholderTextColor={palette.foregroundMuted}
                returnKeyType="done"
                onSubmitEditing={handleAddTemplate}
                className="flex-1 rounded-2xl border border-border bg-card px-4 py-3 font-sans text-base text-foreground"
              />
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('maintenance.checklists.addTemplate')}
                onPress={handleAddTemplate}
                className="w-12 items-center justify-center rounded-2xl bg-brand active:opacity-90"
              >
                <Ionicons name="add" size={22} color={palette.onBrand} />
              </Pressable>
            </View>
          </View>
          <View className="gap-4 pb-2 pt-6">
            <View className="h-px bg-border" />
            <Text className="text-center font-sans text-xs text-foreground-muted">
              {t('common.appName')} · {appVersionLabel()}
            </Text>
          </View>
        </ScrollView>
      )}

      {can('create') && (
        <View className="border-t border-border bg-background px-4 py-3">
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t(
              selectedId != null
                ? 'maintenance.checklistForm.new'
                : 'vehicles.dropdown.goToGarage',
            )}
            disabled={loading}
            onPress={() =>
              router.push(
                selectedId != null
                  ? {
                      pathname: '/checklist-form',
                      params: { vehicleId: String(selectedId) },
                    }
                  : '/garage',
              )
            }
            style={{ opacity: loading ? 0.5 : 1 }}
            className="min-h-14 flex-row items-center justify-center gap-2 rounded-2xl bg-brand px-4 py-4 active:opacity-90"
          >
            <Ionicons
              name={selectedId != null ? 'add' : 'car-sport-outline'}
              size={23}
              color={palette.onBrand}
            />
            <Text className="font-sans-semibold text-base text-on-brand">
              {t(
                selectedId != null
                  ? 'maintenance.checklistForm.new'
                  : 'vehicles.dropdown.goToGarage',
              )}
            </Text>
          </Pressable>
        </View>
      )}
    </SafeAreaView>
  );
}
