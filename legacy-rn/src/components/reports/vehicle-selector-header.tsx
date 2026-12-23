import { useFocusEffect, useRouter } from 'expo-router';
import {
  registerGarageSelection,
  cancelGarageSelection,
} from '@/lib/garage-selection';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useCallback, useEffect, useRef, useState } from 'react';
import { Modal, Pressable, ScrollView, Text, View } from 'react-native';
import { Image } from 'expo-image';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

import { ThemeScope } from '@/components/theme-scope';
import { useAppTheme } from '@/context/settings';
import { displayName, type Vehicle } from '@/db/vehicles';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import type { VehicleScope } from '@/reports/types';
import { VehicleSelectorContent } from '@/components/vehicle-selector-content';

type Props = {
  vehicles: Vehicle[];
  scope: VehicleScope;
  onScope: (scope: VehicleScope) => void;
  onShare?: () => void;
};

export function VehicleSelectorHeader({
  vehicles,
  scope,
  onScope,
  onShare,
}: Props) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const insets = useSafeAreaInsets();
  const [open, setOpen] = useState(false);
  const router = useRouter();
  const garageRequest = useRef<string | null>(null);
  const returnedVehicle = useRef<number | null>(null);
  useEffect(() => () => cancelGarageSelection(garageRequest.current), []);
  useFocusEffect(
    useCallback(() => {
      const id = returnedVehicle.current;
      if (id != null) {
        returnedVehicle.current = null;
        onScope({ kind: 'vehicle', id });
      }
    }, [onScope]),
  );

  const selected =
    scope.kind === 'vehicle'
      ? (vehicles.find((v) => v.id === scope.id) ?? null)
      : null;

  const title = selected
    ? displayName(selected)
    : t('reports.filters.allVehicles');

  return (
    <View>
      <View className="flex-row items-center gap-3 px-4 pb-3 pt-2">
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('vehicles.dropdown.selectVehicle')}
          accessibilityHint={t('reports.header.changeVehicle')}
          onPress={() => setOpen(true)}
          className="min-h-11 flex-1 flex-row items-center gap-3 rounded-2xl border border-border bg-card px-3 py-2 active:opacity-70"
        >
          <VehicleSelectorContent
            vehicle={selected}
            title={title}
            subtitle={
              selected
                ? undefined
                : t('reports.header.allVehiclesSubtitle', {
                    count: vehicles.length,
                  })
            }
          />
        </Pressable>

        {onShare && (
          <Pressable
            accessibilityRole="button"
            accessibilityLabel={t('reports.header.share')}
            onPress={onShare}
            className="h-11 w-11 items-center justify-center rounded-2xl border border-border bg-card active:opacity-70"
          >
            <Ionicons
              name="share-outline"
              size={20}
              color={palette.foreground}
            />
          </Pressable>
        )}
      </View>

      <Modal
        visible={open}
        transparent
        animationType="fade"
        onRequestClose={() => setOpen(false)}
      >
        <ThemeScope className="flex-1">
          <View className="flex-1 justify-end bg-black/50">
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('common.close')}
              onPress={() => setOpen(false)}
              className="absolute inset-0"
            />
            <View
              className="max-h-[70%] rounded-t-[20px] border-t border-border bg-card p-4"
              style={{ paddingBottom: Math.max(insets.bottom, 16) }}
            >
              <Text className="pb-3 font-sans-semibold text-lg text-foreground">
                {t('vehicles.dropdown.yourCars')}
              </Text>

              <Pressable
                accessibilityRole="radio"
                accessibilityState={{ selected: scope.kind === 'all' }}
                onPress={() => {
                  onScope({ kind: 'all' });
                  setOpen(false);
                }}
                className="flex-row items-center gap-3 rounded-2xl px-2 py-3 active:opacity-70"
              >
                <View
                  className={`h-10 w-10 items-center justify-center rounded-xl ${
                    scope.kind === 'all'
                      ? 'bg-brand/20'
                      : 'bg-background-elevated'
                  }`}
                >
                  <Ionicons
                    name={scope.kind === 'all' ? 'checkmark' : 'speedometer'}
                    size={18}
                    color={
                      scope.kind === 'all'
                        ? palette.brand
                        : palette.foregroundMuted
                    }
                  />
                </View>
                <View className="flex-1">
                  <Text className="font-sans-medium text-foreground">
                    {t('reports.filters.allVehicles')}
                  </Text>
                  <Text className="font-sans text-xs text-foreground-muted">
                    {t('reports.header.allVehiclesSubtitle', {
                      count: vehicles.length,
                    })}
                  </Text>
                </View>
              </Pressable>

              <View className="h-px bg-border" />

              <ScrollView style={{ flexShrink: 1 }}>
                {vehicles.map((vehicle) => {
                  const isSelected =
                    scope.kind === 'vehicle' && scope.id === vehicle.id;
                  return (
                    <Pressable
                      key={vehicle.id}
                      accessibilityRole="radio"
                      accessibilityState={{ selected: isSelected }}
                      onPress={() => {
                        onScope({ kind: 'vehicle', id: vehicle.id });
                        setOpen(false);
                      }}
                      className="flex-row items-center gap-3 rounded-2xl px-2 py-3 active:opacity-70"
                    >
                      {vehicle.photoUri ? (
                        <Image
                          source={vehicle.photoUri}
                          style={{ width: 40, height: 40, borderRadius: 12 }}
                          contentFit="cover"
                          transition={200}
                          cachePolicy="memory-disk"
                        />
                      ) : (
                        <View
                          className={`h-10 w-10 items-center justify-center rounded-xl ${
                            isSelected
                              ? 'bg-brand/20'
                              : 'bg-background-elevated'
                          }`}
                        >
                          <Ionicons
                            name={isSelected ? 'checkmark' : 'car-sport'}
                            size={18}
                            color={
                              isSelected
                                ? palette.brand
                                : palette.foregroundMuted
                            }
                          />
                        </View>
                      )}
                      <View className="flex-1">
                        <Text
                          numberOfLines={1}
                          className="font-sans-medium text-foreground"
                        >
                          {displayName(vehicle)}
                        </Text>
                        <Text
                          numberOfLines={1}
                          className="font-sans text-xs text-foreground-muted"
                        >
                          {`${vehicle.make} ${vehicle.model}`.trim()}
                        </Text>
                      </View>
                    </Pressable>
                  );
                })}
              </ScrollView>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('vehicles.dropdown.goToGarage')}
                onPress={() => {
                  setOpen(false);
                  cancelGarageSelection(garageRequest.current);
                  garageRequest.current = registerGarageSelection((vehicle) => {
                    returnedVehicle.current = vehicle.id;
                  });
                  router.push({
                    pathname: '/garage',
                    params: { pickerId: garageRequest.current },
                  });
                }}
                className="mt-3 min-h-12 flex-row items-center justify-center gap-2 rounded-2xl border border-dashed border-border py-3"
              >
                <Ionicons
                  name="car-sport-outline"
                  size={20}
                  color={palette.brand}
                />
                <Text className="font-sans-semibold text-brand">
                  {t('vehicles.dropdown.goToGarage')}
                </Text>
              </Pressable>
            </View>
          </View>
        </ThemeScope>
      </Modal>
    </View>
  );
}
