import Ionicons from '@expo/vector-icons/Ionicons';
import { Image } from 'expo-image';
import { Text, View } from 'react-native';
import { useAppTheme } from '@/context/settings';
import { displayName, type Vehicle } from '@/db/vehicles';
import { getActiveLocaleTag } from '@/i18n/formatting';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { odometerUnitSuffix } from '@/utils/format';

/** Vehicle identity from Reminders, with the dashboard odometer treatment. */
export function VehicleSelectorContent({
  vehicle,
  title,
  subtitle,
}: {
  vehicle: Vehicle | null;
  title?: string;
  subtitle?: string;
}) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const value =
    vehicle?.odometer == null
      ? '—'
      : vehicle.odometer.toLocaleString(getActiveLocaleTag(), {
          maximumFractionDigits: 1,
        });
  const unit = odometerUnitSuffix(vehicle?.odometerUnit);
  return (
    <>
      {vehicle?.photoUri ? (
        <Image
          source={vehicle.photoUri}
          style={{ width: 40, height: 40, borderRadius: 12 }}
          contentFit="cover"
          cachePolicy="memory-disk"
        />
      ) : (
        <View className="h-10 w-10 items-center justify-center rounded-xl bg-background-elevated">
          <Ionicons name="car-sport" size={20} color={palette.brand} />
        </View>
      )}
      <View className="min-w-0 flex-1">
        <Text
          numberOfLines={1}
          className="font-sans-semibold text-base text-foreground"
        >
          {title ??
            (vehicle
              ? displayName(vehicle)
              : t('vehicles.dropdown.selectVehicle'))}
        </Text>
        <Text
          numberOfLines={1}
          className="font-sans text-xs text-foreground-muted"
        >
          {subtitle ??
            (vehicle
              ? [vehicle.make, vehicle.model].filter(Boolean).join(' ') ||
                vehicle.plate ||
                t('vehicles.dropdown.noPlate')
              : '')}
        </Text>
      </View>
      {vehicle ? (
        <View style={{ flexShrink: 1, alignItems: 'flex-end' }}>
          <Text className="font-sans-semibold text-[10px] uppercase tracking-wider text-foreground-muted">
            {t('vehicles.dashboard.odometer')}
          </Text>
          <Text
            className="font-mono-bold text-lg text-brand"
            numberOfLines={1}
            adjustsFontSizeToFit
            minimumFontScale={0.65}
            accessibilityLabel={`${t('vehicles.dashboard.odometer')}: ${value} ${unit}`}
          >
            {value}
            <Text className="font-sans-medium text-xs text-foreground-muted">{` ${unit}`}</Text>
          </Text>
        </View>
      ) : null}
      <Ionicons name="chevron-down" size={18} color={palette.foregroundMuted} />
    </>
  );
}
