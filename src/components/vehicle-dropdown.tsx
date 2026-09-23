import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import { useState } from 'react';
import { Image, Modal, Pressable, Text, TextInput, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

import { displayName, type Vehicle } from '@/db/vehicles';
import { useAppTheme } from '@/context/settings';

type VehicleDropdownProps = {
  vehicles: Vehicle[];
  selectedId: number | null;
  onSelect: (id: number) => void;
  compact?: boolean;
};

export function VehicleDropdown({
  vehicles,
  selectedId,
  onSelect,
  compact,
}: VehicleDropdownProps) {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { palette } = useAppTheme();
  const [open, setOpen] = useState(false);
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

  if (!selected) {
    return null;
  }

  return (
    <View>
      <Pressable
        accessibilityRole="button"
        accessibilityLabel="Select vehicle"
        onPress={openPicker}
        className={
          compact
            ? 'flex-row items-center gap-1.5 rounded-full border border-border bg-card py-2 pl-3 pr-2.5 active:opacity-80'
            : 'flex-row items-center gap-3 rounded-2xl border border-border bg-card p-3 active:opacity-80'
        }
      >
        {compact ? (
          <>
            <Ionicons name="car-sport" size={16} color={palette.brand} />
            <Text
              className="max-w-[140px] font-sans-semibold text-sm text-foreground"
              numberOfLines={1}
            >
              {displayName(selected)}
            </Text>
            <Ionicons name="chevron-down" size={16} color={palette.foregroundMuted} />
          </>
        ) : (
          <>
            {selected.photoUri ? (
              <Image
                source={{ uri: selected.photoUri }}
                className="h-11 w-11 rounded-xl bg-background-elevated"
                resizeMode="cover"
              />
            ) : (
              <View className="h-11 w-11 items-center justify-center rounded-xl bg-background-elevated">
                <Ionicons name="car-sport" size={22} color={palette.foregroundMuted} />
              </View>
            )}
            <View className="flex-1">
              <Text className="font-sans-semibold text-base text-foreground">
                {displayName(selected)}
              </Text>
              <Text className="font-sans text-sm text-foreground-muted">
                {selected.plate || 'No plate'}
              </Text>
            </View>
            <Ionicons name="chevron-down" size={18} color={palette.foregroundMuted} />
          </>
        )}
      </Pressable>

      <Modal
        visible={open}
        transparent
        animationType="fade"
        onRequestClose={() => setOpen(false)}
      >
        <View className="flex-1 justify-end bg-black/50">
          <Pressable
            accessibilityRole="button"
            accessibilityLabel="Close"
            onPress={() => setOpen(false)}
            className="absolute inset-0"
          />
          <View
            className="rounded-t-[20px] border-t border-border bg-card p-4"
            style={{ paddingBottom: Math.max(insets.bottom, 16) }}
          >
            <Text className="pb-2 font-sans-semibold text-lg text-foreground">
              Your cars
            </Text>
            {vehicles.length > 5 ? (
              <View className="mb-2 flex-row items-center gap-2 rounded-2xl border border-border bg-background px-4 py-1">
                <Ionicons name="search" size={18} color={palette.foregroundMuted} />
                <TextInput
                  value={search}
                  onChangeText={setSearch}
                  placeholder="Search cars…"
                  placeholderTextColor={palette.foregroundMuted}
                  returnKeyType="search"
                  className="flex-1 py-2.5 font-sans text-base text-foreground"
                />
                {search !== '' ? (
                  <Pressable
                    accessibilityRole="button"
                    accessibilityLabel="Clear search"
                    onPress={() => setSearch('')}
                    hitSlop={8}
                  >
                    <Ionicons name="close-circle" size={18} color={palette.foregroundMuted} />
                  </Pressable>
                ) : null}
              </View>
            ) : null}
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
                  <View
                    className={`h-9 w-9 items-center justify-center rounded-full ${
                      isSelected ? 'bg-amber/20' : 'bg-background-elevated'
                    }`}
                  >
                    <Ionicons
                      name={isSelected ? 'checkmark' : 'car-sport'}
                      size={18}
                      color={isSelected ? palette.brand : palette.foregroundMuted}
                    />
                  </View>
                  <View className="flex-1">
                    <Text className="font-sans-medium text-foreground">
                      {displayName(v)}
                    </Text>
                    <Text className="font-sans text-sm text-foreground-muted">
                      {v.plate || 'No plate'}
                    </Text>
                  </View>
                </Pressable>
              );
            })}
            <Pressable
              accessibilityRole="button"
              onPress={() => {
                setOpen(false);
                router.push('/vehicle-form');
              }}
              className="mt-2 flex-row items-center justify-center gap-2 rounded-2xl border border-dashed border-border py-3 active:opacity-70"
            >
              <Ionicons name="add" size={18} color={palette.brand} />
              <Text className="font-sans-medium text-brand">Add car</Text>
            </Pressable>
          </View>
        </View>
      </Modal>
    </View>
  );
}