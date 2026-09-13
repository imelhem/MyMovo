import Ionicons from '@expo/vector-icons/Ionicons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useState } from 'react';
import {
  Alert,
  Image,
  KeyboardAvoidingView,
  Platform,
  Pressable,
  ScrollView,
  Text,
  View,
} from 'react-native';

import { FormField } from '@/components/form-field';
import { useAppTheme } from '@/context/settings';
import { getSettingsSnapshot, type OdometerUnit } from '@/db/settings';
import {
  createVehicle,
  getVehicleById,
  updateVehicle,
  VEHICLE_FUEL_TYPES,
} from '@/db/vehicles';
import { saveVehiclePhoto } from '@/utils/photo';
import { odometerUnitSuffix } from '@/utils/format';

const ODOMETER_UNITS: { key: OdometerUnit; label: string }[] = [
  { key: 'km', label: 'km' },
  { key: 'mi', label: 'mi' },
  { key: 'hours', label: 'hrs' },
];

type FieldErrors = {
  make?: string;
  model?: string;
  year?: string;
  odometer?: string;
};

export default function VehicleFormScreen() {
  const { palette } = useAppTheme();
  const db = useSQLiteContext();
  const router = useRouter();
  const params = useLocalSearchParams<{ id?: string }>();
  const editingId = params.id ? Number(params.id) : null;

  const [name, setName] = useState('');
  const [make, setMake] = useState('');
  const [model, setModel] = useState('');
  const [year, setYear] = useState('');
  const [plate, setPlate] = useState('');
  const [odometer, setOdometer] = useState('');
  const [odometerUnit, setOdometerUnit] = useState<OdometerUnit>(
    getSettingsSnapshot().odometerUnit,
  );
  const [fuelType, setFuelType] = useState('');
  const [isPluginHybrid, setIsPluginHybrid] = useState(false);
  const [photoUri, setPhotoUri] = useState<string | null>(null);
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    let active = true;
    async function load() {
      if (!editingId) {
        return;
      }
      const vehicle = await getVehicleById(db, editingId);
      if (!active || !vehicle) {
        return;
      }
      setName(vehicle.name ?? '');
      setMake(vehicle.make);
      setModel(vehicle.model);
      setYear(vehicle.year != null ? String(vehicle.year) : '');
      setPlate(vehicle.plate ?? '');
      setOdometer(
        vehicle.odometer > 0 ? String(vehicle.odometer) : '',
      );
      setOdometerUnit(vehicle.odometerUnit);
      setFuelType(vehicle.fuelType ?? '');
      setIsPluginHybrid(vehicle.isPluginHybrid);
      setPhotoUri(vehicle.photoUri);
    }
    load();
    return () => {
      active = false;
    };
  }, [db, editingId]);

  async function pickVehiclePhoto(fromCamera: boolean) {
    const ImagePicker = await import('expo-image-picker');
    const permission = fromCamera
      ? await ImagePicker.requestCameraPermissionsAsync()
      : await ImagePicker.requestMediaLibraryPermissionsAsync();
    if (!permission.granted) {
      Alert.alert(
        'Permission required',
        fromCamera
          ? 'Camera access is needed to take a vehicle photo.'
          : 'Photo access is needed to add a vehicle photo.',
      );
      return;
    }
    try {
      const result = fromCamera
        ? await ImagePicker.launchCameraAsync({
            mediaTypes: ['images'],
            allowsEditing: true,
            aspect: [4, 3],
            quality: 0.8,
          })
        : await ImagePicker.launchImageLibraryAsync({
            mediaTypes: ['images'],
            allowsEditing: true,
            aspect: [4, 3],
            quality: 0.8,
          });
      if (result.canceled) {
        return;
      }
      const saved = await saveVehiclePhoto(result.assets[0].uri);
      setPhotoUri(saved);
    } catch {
      Alert.alert(
        'Could not add photo',
        'There was a problem saving that image. Please try another one.',
      );
    }
  }

  async function handleSave() {
    const next: FieldErrors = {};
    if (make.trim() === '') {
      next.make = 'Make is required.';
    }
    if (model.trim() === '') {
      next.model = 'Model is required.';
    }
    if (
      year.trim() !== '' &&
      (!/^\d{4}$/.test(year.trim()) ||
        Number(year) < 1900 ||
        Number(year) > 2100)
    ) {
      next.year = 'Enter a valid year (e.g. 2020).';
    }
    const odometerValue = odometer.trim() === '' ? null : Number(odometer);
    if (
      odometerValue != null &&
      (!Number.isFinite(odometerValue) || odometerValue < 0)
    ) {
      next.odometer = 'Enter a valid odometer reading.';
    }
    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    setSaving(true);
    try {
      const input = {
        name,
        make,
        model,
        year,
        plate,
        odometer: odometerValue,
        odometerUnit,
        fuelType,
        isPluginHybrid,
        photoUri,
      };
      if (editingId) {
        await updateVehicle(db, editingId, input);
      } else {
        await createVehicle(db, input);
      }
      router.back();
    } finally {
      setSaving(false);
    }
  }

  return (
    <KeyboardAvoidingView
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      className="flex-1 bg-background"
    >
      <ScrollView
        keyboardShouldPersistTaps="handled"
        contentContainerStyle={{ paddingBottom: 40 }}
      >
        <View className="gap-4 p-4">
          <Text className="font-sans-bold text-2xl text-foreground">
            {editingId ? 'Edit Vehicle' : 'Add Vehicle'}
          </Text>

          <View className="items-center">
            <Pressable
              accessibilityRole="button"
              onPress={() => pickVehiclePhoto(false)}
              className="h-28 w-28 items-center justify-center overflow-hidden rounded-2xl border border-dashed border-border bg-background-elevated active:opacity-80"
            >
              {photoUri ? (
                <Image
                  source={{ uri: photoUri }}
                  className="h-full w-full"
                  resizeMode="cover"
                />
              ) : (
                <View className="items-center gap-1">
                  <Ionicons name="camera" size={28} color={palette.foregroundMuted} />
                  <Text className="font-sans text-xs text-foreground-muted">
                    Add photo
                  </Text>
                </View>
              )}
            </Pressable>
            <View className="mt-2 flex-row gap-2">
              <Pressable
                accessibilityRole="button"
                onPress={() => pickVehiclePhoto(false)}
                className="rounded-full border border-border px-3 py-1.5 active:opacity-70"
              >
                <Text className="font-sans text-sm text-foreground">Library</Text>
              </Pressable>
              <Pressable
                accessibilityRole="button"
                onPress={() => pickVehiclePhoto(true)}
                className="rounded-full border border-border px-3 py-1.5 active:opacity-70"
              >
                <Text className="font-sans text-sm text-foreground">Camera</Text>
              </Pressable>
            </View>
          </View>

          <FormField
            label="Name (optional)"
            value={name}
            onChangeText={setName}
            placeholder="e.g. My Daily Car"
            autoCapitalize="words"
          />
          <FormField
            label="Make"
            value={make}
            onChangeText={setMake}
            placeholder="e.g. Toyota"
            autoCapitalize="words"
            error={errors.make}
          />
          <FormField
            label="Model"
            value={model}
            onChangeText={setModel}
            placeholder="e.g. Corolla"
            autoCapitalize="words"
            error={errors.model}
          />
          <FormField
            label="Year"
            value={year}
            onChangeText={setYear}
            placeholder="e.g. 2020"
            keyboardType="number-pad"
            maxLength={4}
            error={errors.year}
            mono
          />
          <FormField
            label="Plate"
            value={plate}
            onChangeText={setPlate}
            placeholder="e.g. ABC-1234"
            autoCapitalize="characters"
            mono
          />
          <FormField
            label={`Odometer (${odometerUnitSuffix(odometerUnit)})`}
            value={odometer}
            onChangeText={setOdometer}
            placeholder="e.g. 45000"
            keyboardType="number-pad"
            error={errors.odometer}
            hint="Initial reading — updates automatically with your latest record"
            mono
          />
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              Odometer unit
            </Text>
            <View className="flex-row rounded-full bg-background-elevated p-1">
              {ODOMETER_UNITS.map((option) => {
                const active = option.key === odometerUnit;
                return (
                  <Pressable
                    key={option.key}
                    accessibilityRole="radio"
                    accessibilityState={{ selected: active }}
                    onPress={() => setOdometerUnit(option.key)}
                    className={`flex-1 items-center justify-center rounded-full py-2 ${
                      active ? 'bg-brand' : ''
                    }`}
                  >
                    <Text
                      className={`text-sm ${
                        active
                          ? 'font-sans-semibold text-on-brand'
                          : 'font-sans text-foreground'
                      }`}
                    >
                      {option.label}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </View>

          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              Fuel type
            </Text>
            <View className="flex-row flex-wrap gap-2">
              {VEHICLE_FUEL_TYPES.map((option) => {
                const active = option === fuelType;
                return (
                  <Pressable
                    key={option}
                    accessibilityRole="radio"
                    accessibilityState={{ selected: active }}
                    onPress={() => setFuelType(active ? '' : option)}
                    className={`rounded-full border px-3 py-1.5 ${
                      active
                        ? 'border-brand bg-brand'
                        : 'border-border bg-card'
                    }`}
                  >
                    <Text
                      className={`text-sm ${
                        active
                          ? 'font-sans-semibold text-on-brand'
                          : 'font-sans text-foreground'
                      }`}
                    >
                      {option}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </View>
          {fuelType.startsWith('Hybrid') ? (
            <Pressable
              accessibilityRole="checkbox"
              accessibilityState={{ checked: isPluginHybrid }}
              onPress={() => setIsPluginHybrid(!isPluginHybrid)}
              className="flex-row items-center gap-3 rounded-2xl border border-border bg-card px-4 py-3 active:opacity-80"
            >
              <View
                className={`h-6 w-6 items-center justify-center rounded-md border-2 ${
                  isPluginHybrid
                    ? 'border-brand bg-brand'
                    : 'border-border bg-background-elevated'
                }`}
              >
                {isPluginHybrid ? (
                  <Ionicons name="checkmark" size={16} color="#12161A" />
                ) : null}
              </View>
              <View className="flex-1">
                <Text className="font-sans text-base text-foreground">
                  Plug-in hybrid
                </Text>
                <Text className="font-sans text-sm text-foreground-muted">
                  Can be charged with electricity
                </Text>
              </View>
            </Pressable>
          ) : null}

          <View className="flex-row gap-2">
          <Pressable
            accessibilityRole="button"
            onPress={() => router.back()}
            disabled={saving}
            className="flex-1 items-center rounded-2xl border border-border bg-card py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-foreground">
              Cancel
            </Text>
          </Pressable>
          <Pressable
            accessibilityRole="button"
            onPress={handleSave}
            disabled={saving}
            className="flex-1 items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {saving ? 'Saving…' : editingId ? 'Save changes' : 'Add vehicle'}
            </Text>
          </Pressable>
        </View>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
