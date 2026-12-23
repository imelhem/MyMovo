import { readWithTimeout } from '@/utils/read-timeout';
import { useCallback, useEffect, useState } from 'react';
import { Modal, Pressable, Text, View } from 'react-native';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { getVehicleById, displayName, type Vehicle } from '@/db/vehicles';
import { ThemeScope } from '@/components/theme-scope';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';

/** Check the persisted status on selection and again before creating any log. */
export function useInactiveVehicleGuard(
  vehicleId: number | null,
  adding = true,
) {
  const db = useSQLiteContext();
  const router = useRouter();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const [inactive, setInactive] = useState<Vehicle | null>(null);
  const [busy, setBusy] = useState(false);
  const [failed, setFailed] = useState(false);
  const [missing, setMissing] = useState(false);
  useEffect(() => {
    let active = true;
    if (adding && vehicleId != null)
      void readWithTimeout(getVehicleById(db, vehicleId))
        .then((vehicle) => {
          if (active) {
            setInactive(vehicle && !vehicle.isActive ? vehicle : null);
            setMissing(!vehicle);
            setFailed(false);
          }
        })
        .catch(() => {
          if (active) setFailed(true);
        });
    return () => {
      active = false;
    };
  }, [db, vehicleId, adding]);
  const ensureVehicleActive = useCallback(async () => {
    if (!adding) return true;
    if (vehicleId == null) return false;
    try {
      const vehicle = await readWithTimeout(getVehicleById(db, vehicleId));
      setMissing(!vehicle);
      setFailed(false);
      if (!vehicle || !vehicle.isActive) {
        setInactive(vehicle);
        return false;
      }
      return true;
    } catch {
      setFailed(true);
      return false;
    }
  }, [db, vehicleId, adding]);
  async function enable() {
    if (!inactive || inactive.id !== vehicleId || busy) return;
    setBusy(true);
    setFailed(false);
    try {
      const result = await db.runAsync(
        'UPDATE vehicles SET is_active = 1 WHERE id = ?',
        inactive.id,
      );
      if (result.changes !== 1) throw new Error('Vehicle no longer exists');
      setInactive(null);
    } catch {
      setFailed(true);
    } finally {
      setBusy(false);
    }
  }
  const inactiveVehicleDialog = (
    <Modal
      visible={
        adding &&
        (missing || failed || (inactive != null && inactive.id === vehicleId))
      }
      transparent
      animationType="fade"
      onRequestClose={() => {
        if (!busy) router.back();
      }}
    >
      <ThemeScope className="flex-1 items-center justify-center bg-black/50 px-6">
        <View
          style={{ width: '100%', maxWidth: 420 }}
          className="gap-4 rounded-3xl border border-border bg-card p-6"
        >
          <View className="h-12 w-12 items-center justify-center rounded-2xl bg-background-elevated">
            <Ionicons
              name="information-circle-outline"
              size={30}
              color={palette.brand}
            />
          </View>
          <Text
            accessibilityRole="header"
            className="font-sans-bold text-xl text-foreground"
          >
            {t(
              missing || failed
                ? 'common.error'
                : 'vehicles.inactiveLogging.title',
            )}
          </Text>
          <Text className="font-sans text-base text-foreground-muted">
            {missing
              ? t('vehicles.inactiveLogging.missing')
              : failed && !inactive
                ? t('common.loadFailed')
                : t('vehicles.inactiveLogging.message', {
                    name: inactive ? displayName(inactive) : '',
                  })}
          </Text>
          {failed && inactive && (
            <Text
              accessibilityRole="alert"
              className="font-sans text-sm text-danger"
            >
              {t('common.listSelect.saveFailed')}
            </Text>
          )}
          <View className="flex-row gap-3">
            <Pressable
              accessibilityRole="button"
              disabled={busy}
              onPress={() => router.back()}
              className="min-h-12 flex-1 items-center justify-center rounded-2xl border border-border py-3"
            >
              <Text className="font-sans-semibold text-foreground">
                {t('common.close')}
              </Text>
            </Pressable>
            {inactive && (
              <Pressable
                accessibilityRole="button"
                disabled={busy}
                onPress={() => void enable()}
                className="min-h-12 flex-1 items-center justify-center rounded-2xl bg-brand px-2 py-3"
              >
                <Text className="text-center font-sans-semibold text-on-brand">
                  {t('vehicles.inactiveLogging.enable')}
                </Text>
              </Pressable>
            )}
          </View>
        </View>
      </ThemeScope>
    </Modal>
  );
  return { ensureVehicleActive, inactiveVehicleDialog };
}
