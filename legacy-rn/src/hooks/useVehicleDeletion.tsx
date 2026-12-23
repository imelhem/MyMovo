import { useRef, useState } from 'react';
import { Modal, Pressable, Text, View } from 'react-native';
import { useSQLiteContext } from 'expo-sqlite';
import { ThemeScope } from '@/components/theme-scope';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import {
  deleteVehicle,
  vehicleRecordCount,
  displayName,
  type Vehicle,
} from '@/db/vehicles';
import { removeVehiclePhoto } from '@/utils/photo';

/** The second confirmation is required only when related records exist. */
export function useVehicleDeletion(onDeleted: () => void | Promise<void>) {
  const db = useSQLiteContext();
  const { t } = useAppTranslation();
  const [vehicle, setVehicle] = useState<Vehicle | null>(null);
  const [stage, setStage] = useState<1 | 2>(1);
  const [count, setCount] = useState(0);
  const [busy, setBusy] = useState(false);
  const [failed, setFailed] = useState(false);
  const lock = useRef(false);
  function requestDelete(target: Vehicle) {
    if (lock.current) return;
    setVehicle(target);
    setCount(0);
    setStage(1);
    setFailed(false);
  }
  function cancel() {
    if (!lock.current) setVehicle(null);
  }
  async function confirm() {
    if (!vehicle || lock.current) return;
    lock.current = true;
    setBusy(true);
    setFailed(false);
    try {
      let deleted = false;
      await db.withTransactionAsync(async () => {
        const currentCount = await vehicleRecordCount(db, vehicle.id);
        if (currentCount > 0 && (stage === 1 || currentCount !== count)) {
          setCount(currentCount);
          setStage(2);
          return;
        }
        await deleteVehicle(db, vehicle.id);
        deleted = true;
      });
      if (deleted) {
        removeVehiclePhoto(vehicle.photoUri);
        setVehicle(null);
        await onDeleted();
      }
    } catch {
      setFailed(true);
    } finally {
      lock.current = false;
      setBusy(false);
    }
  }
  const deletionDialog = (
    <Modal
      visible={vehicle != null}
      transparent
      animationType="fade"
      onRequestClose={cancel}
    >
      <ThemeScope className="flex-1 justify-center bg-black/60 p-6">
        <View
          accessibilityViewIsModal
          className="w-full max-w-lg gap-4 self-center rounded-3xl border border-border bg-card p-5"
        >
          <Text
            accessibilityRole="header"
            className="font-sans-bold text-xl text-foreground"
          >
            {t(
              stage === 2
                ? 'vehicles.deleteConfirmAgain'
                : 'vehicles.deleteVehicle',
            )}
          </Text>
          <Text className="font-sans text-base text-foreground">
            {t(
              stage === 2
                ? 'vehicles.deleteWithRecords'
                : 'vehicles.deleteFirstPrompt',
              { name: vehicle ? displayName(vehicle) : '', count },
            )}
          </Text>
          {stage === 2 && (
            <Text className="font-sans-semibold text-sm text-danger">
              {t('vehicles.deleteIrreversible')}
            </Text>
          )}
          {failed && (
            <Text
              accessibilityRole="alert"
              className="font-sans text-sm text-danger"
            >
              {t('vehicles.deleteFailed')}
            </Text>
          )}
          <Pressable
            accessibilityRole="button"
            disabled={busy}
            onPress={cancel}
            className="min-h-12 items-center justify-center rounded-xl border border-border bg-background p-3"
          >
            <Text className="font-sans-semibold text-foreground">
              {t('common.cancel')}
            </Text>
          </Pressable>
          <Pressable
            accessibilityRole="button"
            disabled={busy}
            accessibilityState={{ busy, disabled: busy }}
            onPress={() => void confirm()}
            className="min-h-12 items-center justify-center rounded-xl bg-danger p-3"
          >
            <Text className="font-sans-semibold text-white">
              {t(
                busy
                  ? 'common.saving'
                  : stage === 2
                    ? 'vehicles.deleteAllRecords'
                    : 'vehicles.deleteVehicle',
              )}
            </Text>
          </Pressable>
        </View>
      </ThemeScope>
    </Modal>
  );
  return { requestDelete, deletionDialog };
}
