import { canAddVehicle, usePurchases } from '@/purchases/context';
import { VehicleFuelTypeField } from '@/components/vehicle-fuel-type-field';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useState } from 'react';
import {
  Alert,
  Animated,
  Easing,
  KeyboardAvoidingView,
  Platform,
  Pressable,
  ScrollView,
  Text,
  View,
} from 'react-native';
import { Image } from 'expo-image';
import { SafeAreaView } from 'react-native-safe-area-context';

import { FormField } from '@/components/form-field';
import { DriverSelectField } from '@/components/driver-select-field';
import { OnboardingSkipButton } from '@/components/onboarding-skip-button';
import { useAppTheme } from '@/context/settings';
import { useOnboarding } from '@/hooks/useOnboarding';
import { getSettingsSnapshot, type OdometerUnit } from '@/db/settings';
import {
  createVehicle,
  getVehicles,
  VEHICLE_FUEL_TYPES,
  VEHICLE_TYPES,
} from '@/db/vehicles';
import { saveVehiclePhoto } from '@/utils/photo';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import '@/lib/nativewind-interop';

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

export default function OnboardingVehicleScreen() {
  const router = useRouter();
  const purchases = usePurchases();
  const db = useSQLiteContext();
  const { t } = useAppTranslation();
  const { palette } = useAppTheme();
  const { markComplete } = useOnboarding();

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
  const [isPluginHybrid, setIsPluginHybrid] = useState(false);
  const [driverIds, setDriverIds] = useState<number[]>([]);
  const [photoUri, setPhotoUri] = useState<string | null>(null);
  const [errors, setErrors] = useState<FieldErrors>({});
  const [saving, setSaving] = useState(false);

  // Entrance for the header row (title + skip action).
  const [entrance] = useState(() => new Animated.Value(0));

  useEffect(() => {
    Animated.timing(entrance, {
      toValue: 1,
      duration: 420,
      delay: 60,
      easing: Easing.out(Easing.cubic),
      useNativeDriver: true,
    }).start();
  }, [entrance]);

  /** Skips vehicle setup — the user can add a car later from the garage. */
  const handleSkip = async () => {
    await markComplete();
    router.replace('/(tabs)');
  };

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
    const odometerValue = odometer.trim() === '' ? null : Number(odometer);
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
      if (purchases.supported && true) {
        if (
          !purchases.ready ||
          !canAddVehicle((await getVehicles(db)).length, purchases.hasPro)
        ) {
          router.push('/pro');
          return;
        }
      }
      await createVehicle(db, {
        name: name.trim() || undefined,
        make,
        model,
        year: year.trim() || undefined,
        plate: plate.trim() || undefined,
        odometer: odometerValue,
        odometerUnit,
        fuelType,
        vehicleType,
        isPluginHybrid,
        driverId: driverIds[0] ?? null,
        photoUri,
      });
      await markComplete();
      router.replace('/(tabs)');
    } catch {
      Alert.alert(t('common.dialog.notAvailable'));
    } finally {
      setSaving(false);
    }
  }

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <KeyboardAvoidingView
        behavior={Platform.OS === 'ios' ? 'padding' : undefined}
        className="flex-1"
      >
        <ScrollView
          keyboardShouldPersistTaps="handled"
          contentContainerClassName="gap-4 p-4 pb-20"
        >
          <Animated.View
            style={{
              opacity: entrance,
              transform: [
                {
                  translateY: entrance.interpolate({
                    inputRange: [0, 1],
                    outputRange: [12, 0],
                    extrapolate: 'clamp',
                  }),
                },
              ],
            }}
          >
            <View className="px-4">
              <Text className="font-sans-bold text-2xl text-foreground">
                {t('onboarding.vehicle.title')}
              </Text>
              <Text className="mt-2 text-center font-sans text-sm text-foreground-muted">
                {t('onboarding.vehicle.subtitle')}
              </Text>
            </View>
          </Animated.View>

          {/* Escape hatch: the vehicle can be added later from the garage. */}
          <OnboardingSkipButton
            label={t('onboarding.vehicle.skip')}
            accessibilityHint={t('onboarding.vehicle.skipHint')}
            onPress={() => void handleSkip()}
          />

          <View className="gap-4 px-4">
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
              label={t('onboarding.vehicle.odometer', {
                unit: odometerUnit === 'hours' ? 'hrs' : odometerUnit,
              })}
              value={odometer}
              onChangeText={setOdometer}
              placeholder={t('vehicles.form.odometerPlaceholder')}
              keyboardType="number-pad"
              error={errors.odometer}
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
                        {t(`vehicles.type.${option}`, {
                          defaultValue: option,
                        })}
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
              }}
              error={errors.fuelType}
            />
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
          </View>

          <View className="flex-row gap-2 px-4">
            <Pressable
              accessibilityRole="button"
              onPress={() => {
                if (router.canGoBack()) {
                  router.back();
                } else {
                  router.replace('/onboarding/language');
                }
              }}
              disabled={saving}
              className="flex-1 items-center rounded-2xl border border-border bg-card py-4 active:opacity-90"
            >
              <Text className="font-sans-semibold text-base text-foreground">
                {t('common.back')}
              </Text>
            </Pressable>
            <Pressable
              accessibilityRole="button"
              onPress={handleSave}
              disabled={saving}
              className="flex-1 items-center rounded-2xl bg-brand py-4 active:opacity-90"
            >
              <Text className="font-sans-semibold text-base text-on-brand">
                {saving ? t('common.saving') : t('onboarding.vehicle.create')}
              </Text>
            </Pressable>
          </View>
        </ScrollView>
      </KeyboardAvoidingView>
    </SafeAreaView>
  );
}
