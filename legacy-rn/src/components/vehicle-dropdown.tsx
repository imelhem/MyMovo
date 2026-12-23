import {
  registerGarageSelection,
  cancelGarageSelection,
} from '@/lib/garage-selection';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import { useEffect, useRef, useState } from 'react';
import {
  Modal,
  Pressable,
  ScrollView,
  Text,
  TextInput,
  View,
  useWindowDimensions,
} from 'react-native';
import { Image } from 'expo-image';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

import { VehicleSelectorContent } from '@/components/vehicle-selector-content';
import { ThemeScope } from '@/components/theme-scope';
import { displayName, type Vehicle } from '@/db/vehicles';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type VehicleDropdownProps = {
  vehicles: Vehicle[];
  selectedId: number | null;
  onSelect: (id: number, vehicle?: Vehicle) => void;
  compact?: boolean;
};

export function VehicleDropdown({
  vehicles,
  selectedId,
  onSelect,
}: VehicleDropdownProps) {
  const router = useRouter();
  const { height } = useWindowDimensions();
  const insets = useSafeAreaInsets();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const [open, setOpen] = useState(false);
  const garageRequest = useRef<string | null>(null);
  useEffect(() => () => cancelGarageSelection(garageRequest.current), []);
  const [search, setSearch] = useState('');
  const selected = vehicles.find((v) => v.id === selectedId) ?? null;

  function openPicker() {
    setSearch('');
    setOpen(true);
  }

  const visibleVehicles =
    vehicles.length > 5 && search.trim() !== ''
      ? vehicles.filter((v) =>
          `${displayName(v)} ${v.plate ?? ''}`
            .toLowerCase()
            .includes(search.trim().toLowerCase()),
        )
      : vehicles;

  return (
    <View>
      <Pressable
        accessibilityRole="button"
        accessibilityLabel={t('vehicles.dropdown.selectVehicle')}
        onPress={openPicker}
        accessibilityState={{ expanded: open }}
        className="min-h-11 flex-row items-center gap-3 rounded-2xl border border-border bg-card px-3 py-2 active:opacity-70"
      >
        <VehicleSelectorContent vehicle={selected} />
      </Pressable>

      <Modal
        visible={open}
        transparent
        animationType="fade"
        onRequestClose={() => setOpen(false)}
      >
        {open && (
          <ThemeScope className="flex-1">
            <View className="flex-1 justify-end bg-black/50">
              <Pressable
                accessibilityRole="button"
                accessibilityLabel={t('common.close')}
                onPress={() => setOpen(false)}
                className="absolute inset-0"
              />
              <View
                className="rounded-t-[20px] border-t border-border bg-card p-4"
                style={{
                  paddingBottom: Math.max(insets.bottom, 16),
                  maxHeight: height - insets.top - 24,
                }}
              >
                <Text className="pb-2 font-sans-semibold text-lg text-foreground">
                  {t('vehicles.dropdown.yourCars')}
                </Text>
                {vehicles.length > 5 ? (
                  <View className="mb-2 flex-row items-center gap-2 rounded-2xl border border-border bg-background px-4 py-1">
                    <Ionicons
                      name="search"
                      size={18}
                      color={palette.foregroundMuted}
                    />
                    <TextInput
                      value={search}
                      onChangeText={setSearch}
                      placeholder={t('vehicles.dropdown.searchCars')}
                      placeholderTextColor={palette.foregroundMuted}
                      returnKeyType="search"
                      className="flex-1 py-2.5 font-sans text-base text-foreground"
                    />
                    {search !== '' ? (
                      <Pressable
                        accessibilityRole="button"
                        accessibilityLabel={t('common.search.clearSearch')}
                        onPress={() => setSearch('')}
                        hitSlop={8}
                      >
                        <Ionicons
                          name="close-circle"
                          size={18}
                          color={palette.foregroundMuted}
                        />
                      </Pressable>
                    ) : null}
                  </View>
                ) : null}
                <ScrollView keyboardShouldPersistTaps="handled">
                  {visibleVehicles.map((v) => {
                    const isSelected = v.id === selectedId;
                    return (
                      <Pressable
                        key={v.id}
                        accessibilityRole="radio"
                        accessibilityState={{ selected: isSelected }}
                        onPress={() => {
                          onSelect(v.id);
                          setOpen(false);
                        }}
                        className="flex-row items-center gap-3 rounded-2xl px-2 py-3 active:opacity-70"
                      >
                        {v.photoUri ? (
                          <Image
                            source={v.photoUri}
                            className="h-11 w-11 rounded-xl bg-background-elevated"
                            contentFit="cover"
                            transition={200}
                            cachePolicy="memory-disk"
                          />
                        ) : (
                          <View
                            className={`h-11 w-11 items-center justify-center rounded-xl ${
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
                        {isSelected && v.photoUri ? (
                          <View className="h-6 w-6 items-center justify-center rounded-full bg-brand">
                            <Ionicons
                              name="checkmark"
                              size={14}
                              color={palette.onBrand}
                            />
                          </View>
                        ) : null}
                        <View className="flex-1">
                          <Text className="font-sans-medium text-foreground">
                            {displayName(v)}
                          </Text>
                          <Text className="font-sans text-sm text-foreground-muted">
                            {v.plate || t('vehicles.dropdown.noPlate')}
                          </Text>
                        </View>
                      </Pressable>
                    );
                  })}
                </ScrollView>
                <Pressable
                  accessibilityRole="button"
                  onPress={() => {
                    setOpen(false);
                    cancelGarageSelection(garageRequest.current);
                    garageRequest.current = registerGarageSelection((vehicle) =>
                      onSelect(vehicle.id, vehicle),
                    );
                    router.push({
                      pathname: '/garage',
                      params: { pickerId: garageRequest.current },
                    });
                  }}
                  className="mt-2 flex-row items-center justify-center gap-2 rounded-2xl border border-dashed border-border py-3 active:opacity-70"
                >
                  <Ionicons
                    name="car-sport-outline"
                    size={18}
                    color={palette.brand}
                  />
                  <Text className="font-sans-medium text-brand">
                    {t('vehicles.dropdown.goToGarage')}
                  </Text>
                </Pressable>
              </View>
            </View>
          </ThemeScope>
        )}
      </Modal>
    </View>
  );
}
