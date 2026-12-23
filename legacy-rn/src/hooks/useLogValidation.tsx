import { Trans } from 'react-i18next';
import { ThemeScope } from '@/components/theme-scope';
import { useEffect, useRef, useState } from 'react';
import { Modal, Pressable, ScrollView, Text, View } from 'react-native';
import { useSQLiteContext } from 'expo-sqlite';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { loadValidationHistory } from '@/db/logValidation';
import { checkLog, type LogDraft, type LogIssue } from '@/utils/log-validation';
import { getVehicleById } from '@/db/vehicles';
import {
  convertLiters,
  convertPricePerFillUnit,
  fillUnitSuffix,
  formatFillAmount,
  formatKm,
  formatMoney,
} from '@/utils/format';
import { todayISO } from '@/utils/date';
import { readWithTimeout } from '@/utils/read-timeout';

/** One shared, web/native confirmation surface. No write proceeds on review/dismiss. */
export function useLogValidation() {
  const db = useSQLiteContext();
  const { t } = useAppTranslation();
  const [review, setReview] = useState<LogIssue[] | null>(null);
  const [checking, setChecking] = useState(false);
  const pending = useRef<((accept: boolean) => void) | null>(null);
  const busy = useRef(false);
  const mounted = useRef(true);
  useEffect(() => {
    mounted.current = true;
    return () => {
      mounted.current = false;
      pending.current?.(false);
      pending.current = null;
    };
  }, []);
  function respond(accept: boolean) {
    const resolve = pending.current;
    pending.current = null;
    setReview(null);
    resolve?.(accept);
  }
  async function validateLog(draft: LogDraft): Promise<boolean> {
    if (busy.current) return false;
    busy.current = true;
    setChecking(true);
    try {
      const [history, vehicle] = await readWithTimeout(
        Promise.all([
          loadValidationHistory(db, draft.vehicleId, draft),
          getVehicleById(db, draft.vehicleId),
        ]),
      );
      draft = { ...draft, meterUnit: vehicle?.odometerUnit };
      if (!mounted.current) return false;
      setChecking(false);
      const issues = checkLog(draft, history, todayISO());
      if (!issues.length) return true;
      setReview(
        issues.map((issue) => {
          if (issue.code !== 'unusualValue' || !issue.values) return issue;
          const display = (value: number) => {
            if (issue.field === 'amount') return formatMoney(value);
            if (issue.field === 'distance')
              return formatKm(value, vehicle?.odometerUnit);
            const electric =
              draft.category?.trim().toLowerCase() === 'electric';
            if (issue.field === 'quantity')
              return `${formatFillAmount(electric ? value : convertLiters(value))} ${electric ? 'kWh' : fillUnitSuffix()}`;
            return `${formatMoney(electric ? value : convertPricePerFillUnit(value))}/${electric ? 'kWh' : fillUnitSuffix()}`;
          };
          return {
            ...issue,
            values: {
              ...issue.values,
              value: display(Number(issue.values.value)),
              usual: display(Number(issue.values.usual)),
            },
          };
        }),
      );
      const accepted = await new Promise<boolean>((resolve) => {
        pending.current = resolve;
      });
      if (
        !accepted ||
        issues.some((i) => i.severity === 'error') ||
        !mounted.current
      )
        return false;
      // This records acknowledgement of a draft, not a claim that its save succeeded.
      await db.runAsync(
        'INSERT INTO log_validation_acknowledgements (vehicle_id, kind, record_id, draft_json, warnings_json) VALUES (?, ?, ?, ?, ?)',
        draft.vehicleId,
        draft.kind,
        draft.id ?? null,
        JSON.stringify(draft),
        JSON.stringify(issues),
      );
      return mounted.current;
    } catch {
      if (mounted.current) {
        setChecking(false);
        setReview([
          { code: 'checkFailed', field: 'record', severity: 'error' },
        ]);
        await new Promise<boolean>((resolve) => {
          pending.current = resolve;
        });
      }
      return false;
    } finally {
      busy.current = false;
      if (mounted.current) setChecking(false);
    }
  }
  const blocked = review?.some((issue) => issue.severity === 'error');
  const validationDialog = (
    <Modal
      // Routine checks normally finish immediately. Opening a native modal for
      // that interval flashes a dialog on every valid save.
      visible={review != null}
      transparent
      animationType="fade"
      onRequestClose={() => {
        if (!checking) respond(false);
      }}
    >
      <ThemeScope className="flex-1 justify-center bg-black/60 p-5">
        <View
          accessibilityViewIsModal
          className="max-h-[85%] w-full max-w-xl self-center rounded-3xl border border-border bg-background p-5"
        >
          <Text
            accessibilityRole="header"
            className="font-sans-bold text-xl text-foreground"
          >
            {t(
              blocked
                ? 'common.logValidation.fixTitle'
                : 'common.logValidation.title',
            )}
          </Text>
          {(checking ||
            !review?.some((issue) => issue.code === 'zeroCost')) && (
            <Text className="mt-2 font-sans text-sm text-foreground-muted">
              {t(
                checking
                  ? 'common.logValidation.checking'
                  : 'common.logValidation.description',
              )}
            </Text>
          )}
          <ScrollView className="my-4" contentContainerStyle={{ gap: 12 }}>
            {review?.map((issue, index) => (
              <View
                key={`${issue.code}-${issue.field}-${index}`}
                className="rounded-xl border border-border bg-card p-3"
              >
                <Text className="font-sans-semibold text-sm text-foreground">
                  {t(`common.logValidation.fields.${issue.field}`)}
                </Text>
                <Text className="mt-1 font-sans text-sm text-foreground-muted">
                  {issue.code === 'zeroCost' ? (
                    <Trans
                      i18nKey="common:logValidation.issues.zeroCost"
                      components={{
                        bold: (
                          <Text
                            style={{
                              fontFamily: 'FiraSans_700Bold',
                              fontWeight: '700',
                            }}
                          />
                        ),
                      }}
                    />
                  ) : (
                    t(`common.logValidation.issues.${issue.code}`, issue.values)
                  )}
                </Text>
              </View>
            ))}
          </ScrollView>
          {!checking && (
            <View className="gap-3">
              <Pressable
                accessibilityRole="button"
                onPress={() => respond(false)}
                className="rounded-xl border border-brand p-3"
              >
                <Text className="text-center font-sans-semibold text-brand">
                  {t(
                    review?.some((issue) => issue.code === 'zeroCost')
                      ? 'common.cancel'
                      : 'common.logValidation.review',
                  )}
                </Text>
              </Pressable>
              {!blocked && (
                <Pressable
                  accessibilityRole="button"
                  onPress={() => respond(true)}
                  className="rounded-xl bg-brand p-3"
                >
                  <Text className="text-center font-sans-semibold text-on-brand">
                    {t('common.logValidation.saveAnyway')}
                  </Text>
                </Pressable>
              )}
            </View>
          )}
        </View>
      </ThemeScope>
    </Modal>
  );
  return { validateLog, validationDialog };
}
