import { canAddVehicle, usePurchases } from '@/purchases/context';
import { VehicleFuelTypeField } from '@/components/vehicle-fuel-type-field';
import { syncSafetyChecks } from '@/db/safetyChecks';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useState } from 'react';
import {
  Alert,
  KeyboardAvoidingView,
  Platform,
  Pressable,
  ScrollView,
  Text,
  View,
} from 'react-native';
import { Image } from 'expo-image';

import { FormField } from '@/components/form-field';
import { DriverSelectField } from '@/components/driver-select-field';
import { useAppTheme } from '@/context/settings';
import { getSettingsSnapshot, type OdometerUnit } from '@/db/settings';
import {
  createVehicle,
  getVehicles,
  isDieselFuel,
  getVehicleById,
  getVehicleDriverIds,
  hasLogRecords,
  setVehicleDrivers,
  updateVehicle,
  VEHICLE_FUEL_TYPES,
  VEHICLE_TYPES,
} from '@/db/vehicles';
import { removeVehiclePhoto, saveVehiclePhoto } from '@/utils/photo';
import { odometerUnitSuffix } from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';

const ODOMETER_UNITS: { key: OdometerUnit; labelKey: string }[] = [
  { key: 'km', labelKey: 'vehicles.form.unitKm' },
  { key: 'mi', labelKey: 'vehicles.form.unitMi' },
  { key: 'hours', labelKey: 'vehicles.form.unitHrs' },
];

type FieldErrors = {
  fuelType?: string;
  make?: string;
  model?: string;
  year?: string;
  odometer?: string;
};

export default function VehicleFormScreen() {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const router = useRouter();
  const purchases = usePurchases();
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
  const [vehicleType, setVehicleType] = useState('Car');
  const [hasAdblue, setHasAdblue] = useState(false);
  const [isPluginHybrid, setIsPluginHybrid] = useState(false);
  const [driverIds, setDriverIds] = useState<number[]>([]);
  const [photoUri, setPhotoUri] = useState<string | null>(null);
  const [odometerLocked, setOdometerLocked] = useState(false);
  const [originalOdometer, setOriginalOdometer] = useState<number | null>(null);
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
      setOdometer(vehicle.odometer > 0 ? String(vehicle.odometer) : '');
      setOriginalOdometer(vehicle.odometer);
      setOdometerLocked(await hasLogRecords(db, editingId));
      setOdometerUnit(vehicle.odometerUnit);
      setFuelType(vehicle.fuelType ?? '');
      setVehicleType(vehicle.vehicleType);
      setIsPluginHybrid(vehicle.isPluginHybrid);
      setHasAdblue(vehicle.hasAdblue);
      setDriverIds(await getVehicleDriverIds(db, vehicle.id));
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
        t('common.permissions.required'),
        fromCamera
          ? t('vehicles.form.photoCameraAccess')
          : t('vehicles.form.photoLibraryAccess'),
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
      // Remove the old photo file when replacing, to avoid storage leaks
      if (photoUri) {
        removeVehiclePhoto(photoUri);
      }
      const saved = await saveVehiclePhoto(result.assets[0].uri);
      setPhotoUri(saved);
    } catch {
      Alert.alert(
        t('common.permissions.couldNotAddPhoto'),
        t('vehicles.form.couldNotSavePhoto'),
      );
    }
  }

  async function handleSave() {
    const next: FieldErrors = {};
    if (!VEHICLE_FUEL_TYPES.includes(fuelType))
      next.fuelType = t('vehicles.form.fuelTypeRequired');
    if (make.trim() === '') {
      next.make = t('vehicles.form.makeRequired');
    }
    if (model.trim() === '') {
      next.model = t('vehicles.form.modelRequired');
    }
    if (
      year.trim() !== '' &&
      (!/^\d{4}$/.test(year.trim()) ||
        Number(year) < 1900 ||
        Number(year) > 2100)
    ) {
      next.year = t('common.validation.invalidYear');
    }
    const odometerValue =
      odometerLocked && originalOdometer != null
        ? originalOdometer
        : odometer.trim() === ''
          ? null
          : Number(odometer);
    if (
      odometerValue != null &&
      (!Number.isFinite(odometerValue) || odometerValue < 0)
    ) {
      next.odometer = t('common.validation.invalidOdometer');
    }
    setErrors(next);
    if (Object.keys(next).length > 0) {
      return;
    }

    setSaving(true);
    try {
      if (purchases.supported && !editingId) {
        if (
          !purchases.ready ||
          !canAddVehicle((await getVehicles(db)).length, purchases.hasPro)
        ) {
          router.push('/pro');
          return;
        }
      }
      const input = {
        name,
        make,
        model,
        year,
        plate,
        vehicleType,
        odometer: odometerValue,
        odometerUnit,
        fuelType,
        isPluginHybrid,
        hasAdblue: isDieselFuel(fuelType) && hasAdblue,
        driverId: driverIds[0] ?? null,
        photoUri,
      };
      if (editingId) {
        await updateVehicle(db, editingId, input);
        // A vehicle can be shared by several drivers; the links live in their
        // own table, and the first driver is mirrored by setVehicleDrivers.
        await setVehicleDrivers(db, editingId, driverIds);
        await syncSafetyChecks(db, editingId);
      } else {
        const created = await createVehicle(db, input);
        if (created) await syncSafetyChecks(db, created.id);
        if (created && driverIds.length > 0) {
          await setVehicleDrivers(db, created.id, driverIds);
        }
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
            {editingId ? t('vehicles.editVehicle') : t('vehicles.addVehicle')}
          </Text>

          <View className="items-center">
            <Pressable
              accessibilityRole="button"
              onPress={() => pickVehiclePhoto(false)}
              className="h-28 w-28 items-center justify-center overflow-hidden rounded-2xl border border-dashed border-border bg-background-elevated active:opacity-80"
            >
              {photoUri ? (
                <Image
                  source={photoUri}
                  className="h-full w-full"
                  contentFit="cover"
                  transition={200}
                  cachePolicy="memory-disk"
                />
              ) : (
                <View className="items-center gap-1">
                  <Ionicons
                    name="camera"
                    size={28}
                    color={palette.foregroundMuted}
                  />
                  <Text className="font-sans text-xs text-foreground-muted">
                    {t('vehicles.form.addPhoto')}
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
                <Text className="font-sans text-sm text-foreground">
                  {t('vehicles.form.library')}
                </Text>
              </Pressable>
              <Pressable
                accessibilityRole="button"
                onPress={() => pickVehiclePhoto(true)}
                className="rounded-full border border-border px-3 py-1.5 active:opacity-70"
              >
                <Text className="font-sans text-sm text-foreground">
                  {t('vehicles.form.camera')}
                </Text>
              </Pressable>
              {photoUri && (
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel={t('vehicles.form.removePhoto')}
                  onPress={() => {
                    removeVehiclePhoto(photoUri);
                    setPhotoUri(null);
                  }}
                  className="rounded-full border border-border px-3 py-1.5 active:opacity-70"
                >
                  <Text className="font-sans text-sm text-danger">
                    {t('vehicles.form.removePhoto')}
                  </Text>
                </Pressable>
              )}
            </View>
          </View>

          <FormField
            label={t('vehicles.form.name')}
            value={name}
            onChangeText={setName}
            placeholder={t('vehicles.form.namePlaceholder')}
            autoCapitalize="words"
          />
          <FormField
            label={t('vehicles.form.make')}
            value={make}
            onChangeText={setMake}
            placeholder={t('vehicles.form.makePlaceholder')}
            autoCapitalize="words"
            error={errors.make}
          />
          <FormField
            label={t('vehicles.form.model')}
            value={model}
            onChangeText={setModel}
            placeholder={t('vehicles.form.modelPlaceholder')}
            autoCapitalize="words"
            error={errors.model}
          />
          <FormField
            label={t('vehicles.form.year')}
            value={year}
            onChangeText={setYear}
            placeholder={t('vehicles.form.yearPlaceholder')}
            keyboardType="number-pad"
            maxLength={4}
            error={errors.year}
            mono
          />
          <FormField
            label={t('vehicles.form.plate')}
            value={plate}
            onChangeText={setPlate}
            placeholder={t('vehicles.form.platePlaceholder')}
            autoCapitalize="characters"
            mono
          />
          <FormField
            label={t('vehicles.form.odometer', {
              unit: odometerUnitSuffix(odometerUnit),
            })}
            value={odometer}
            onChangeText={setOdometer}
            placeholder={t('vehicles.form.odometerPlaceholder')}
            keyboardType="number-pad"
            error={errors.odometer}
            hint={
              odometerLocked
                ? t('vehicles.form.lockedOdometer')
                : t('vehicles.form.initialReadingHint')
            }
            editable={!odometerLocked}
            mono
          />
          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {t('vehicles.form.odometerUnit')}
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
                      {t(option.labelKey)}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </View>

          <View className="gap-1.5">
            <Text className="font-sans-medium text-sm text-foreground">
              {t('vehicles.form.vehicleType')}
            </Text>
            <View className="flex-row flex-wrap gap-2">
              {VEHICLE_TYPES.map((option) => {
                const active = option === vehicleType;
                return (
                  <Pressable
                    key={option}
                    accessibilityRole="radio"
                    accessibilityState={{ selected: active }}
                    onPress={() => setVehicleType(option)}
                    className={`flex-row items-center gap-1.5 rounded-full border px-3 py-1.5 ${
                      active ? 'border-brand bg-brand' : 'border-border bg-card'
                    }`}
                  >
                    <Text
                      className={`text-sm ${
                        active
                          ? 'font-sans-semibold text-on-brand'
                          : 'font-sans text-foreground'
                      }`}
                    >
                      {t(`vehicles.type.${option}`, { defaultValue: option })}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </View>

          <VehicleFuelTypeField
            value={fuelType}
            onChange={(value) => {
              setFuelType(value);
              setErrors((current) => ({ ...current, fuelType: undefined }));
              if (!isDieselFuel(value)) setHasAdblue(false);
            }}
            error={errors.fuelType}
          />
          {isDieselFuel(fuelType) && (
            <View className="gap-2 rounded-2xl border border-border bg-card p-4">
              <Text className="font-sans-semibold text-base text-foreground">
                {t('vehicles.form.adblueQuestion')}
              </Text>
              <Text className="font-sans text-sm text-foreground-muted">
                {t('vehicles.form.adblueHint')}
              </Text>
              <View className="flex-row gap-3">
                {[true, false].map((value) => (
                  <Pressable
                    key={String(value)}
                    accessibilityRole="radio"
                    accessibilityState={{ selected: hasAdblue === value }}
                    onPress={() => setHasAdblue(value)}
                    className={`rounded-xl border px-5 py-3 ${hasAdblue === value ? 'border-brand bg-brand' : 'border-border bg-background'}`}
                  >
                    <Text
                      className={`font-sans-semibold ${hasAdblue === value ? 'text-on-brand' : 'text-foreground'}`}
                    >
                      {t(
                        value
                          ? 'vehicles.form.adblueYes'
                          : 'vehicles.form.adblueNo',
                      )}
                    </Text>
                  </Pressable>
                ))}
              </View>
            </View>
          )}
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
                  {t('vehicles.form.pluginHybrid')}
                </Text>
                <Text className="font-sans text-sm text-foreground-muted">
                  {t('vehicles.form.pluginHybridHint')}
                </Text>
              </View>
            </Pressable>
          ) : null}

          <DriverSelectField
            label={t('maintenance.drivers.assign')}
            value={driverIds}
            onChange={setDriverIds}
            placeholder={t('maintenance.drivers.assignPlaceholder')}
          />

          <View className="flex-row gap-2">
            <Pressable
              accessibilityRole="button"
              onPress={() => router.back()}
              disabled={saving}
              className="flex-1 items-center rounded-2xl border border-border bg-card py-4 active:opacity-90"
            >
              <Text className="font-sans-semibold text-base text-foreground">
                {t('common.cancel')}
              </Text>
            </Pressable>
            <Pressable
              accessibilityRole="button"
              onPress={handleSave}
              disabled={saving}
              className="flex-1 items-center rounded-2xl bg-brand py-4 active:opacity-90"
            >
              <Text className="font-sans-semibold text-base text-on-brand">
                {saving
                  ? t('common.saving')
                  : editingId
                    ? t('vehicles.form.saveChanges')
                    : t('vehicles.form.addVehicle')}
              </Text>
            </Pressable>
          </View>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
