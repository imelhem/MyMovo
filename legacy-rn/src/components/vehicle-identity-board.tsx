import Ionicons from '@expo/vector-icons/Ionicons';
import MaterialCommunityIcons from '@expo/vector-icons/MaterialCommunityIcons';
import { Text, View } from 'react-native';
import type { Vehicle } from '@/db/vehicles';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { formatKm, fuelTypeLabel } from '@/utils/format';

export function VehicleIdentityBoard({ vehicle }: { vehicle: Vehicle }) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const hybrid = vehicle.fuelType?.startsWith('Hybrid') ?? false;
  const electric = vehicle.fuelType === 'Electric';
  return (
    <View className="gap-3">
      <View className="gap-3 rounded-3xl border border-border bg-card p-4">
        <Text className="font-sans-semibold text-xs uppercase tracking-wider text-foreground-muted">
          {t('vehicles.detail.plate')}
        </Text>
        <View
          accessibilityLabel={`${t('vehicles.detail.plate')}: ${vehicle.plate || '—'}`}
          style={{
            backgroundColor: '#fcfcf5',
            borderColor: '#26343a',
            borderWidth: 2,
            borderRadius: 10,
            // A license plate is a physical graphic; its band and number do not mirror.
            direction: 'ltr',
            flexDirection: 'row',
            minHeight: 76,
            overflow: 'hidden',
          }}
        >
          <View
            style={{
              backgroundColor: palette.brand,
              width: 36,
              alignItems: 'center',
              justifyContent: 'center',
            }}
          >
            <Ionicons
              name="car-sport-outline"
              size={21}
              color={palette.onBrand}
            />
          </View>
          <View
            style={{
              flex: 1,
              paddingHorizontal: 16,
              paddingVertical: 14,
              justifyContent: 'center',
            }}
          >
            <Text
              numberOfLines={1}
              adjustsFontSizeToFit
              minimumFontScale={0.5}
              style={{
                color: '#18252b',
                textAlign: 'center',
                letterSpacing: 3,
                fontSize: 28,
              }}
              className="font-mono-bold"
            >
              {vehicle.plate || '—'}
            </Text>
          </View>
        </View>
      </View>
      <View className="flex-row gap-3">
        <View className="min-w-0 flex-1 gap-3 rounded-3xl border border-border bg-card p-4">
          <View className="h-11 w-11 items-center justify-center rounded-2xl bg-brand/15">
            <MaterialCommunityIcons
              name={electric ? 'ev-station' : 'gas-station'}
              size={27}
              color={palette.brand}
            />
          </View>
          <Text className="font-sans-semibold text-xs uppercase tracking-wider text-foreground-muted">
            {t('vehicles.detail.fuelType')}
          </Text>
          <Text className="font-sans-semibold text-lg text-foreground">
            {vehicle.fuelType ? fuelTypeLabel(vehicle.fuelType) : '—'}
          </Text>
          {hybrid && (
            <View className="flex-row flex-wrap items-center gap-2 rounded-xl bg-background-elevated p-2">
              <MaterialCommunityIcons
                name="car-electric"
                size={23}
                color={palette.live}
              />
              <Text className="font-sans-medium text-xs text-foreground">
                {fuelTypeLabel('Hybrid')}
              </Text>
            </View>
          )}
          {hybrid && vehicle.isPluginHybrid && (
            <View className="flex-row flex-wrap items-center gap-2 rounded-xl bg-background-elevated p-2">
              <MaterialCommunityIcons
                name="power-plug"
                size={23}
                color={palette.brand}
              />
              <Text className="font-sans-medium text-xs text-foreground">
                PHEV · {t('vehicles.form.pluginHybrid')}
              </Text>
            </View>
          )}
        </View>
        <View className="min-w-0 flex-1 gap-3 rounded-3xl border border-border bg-card p-4">
          <View className="h-11 w-11 items-center justify-center rounded-2xl bg-brand/15">
            <Ionicons
              name={
                vehicle.odometerUnit === 'hours'
                  ? 'time-outline'
                  : 'speedometer-outline'
              }
              size={25}
              color={palette.brand}
            />
          </View>
          <Text className="font-sans-semibold text-xs uppercase tracking-wider text-foreground-muted">
            {t('vehicles.detail.odometer')}
          </Text>
          <Text
            numberOfLines={2}
            adjustsFontSizeToFit
            minimumFontScale={0.6}
            className="font-mono-bold text-2xl text-brand"
          >
            {vehicle.odometer != null
              ? formatKm(vehicle.odometer, vehicle.odometerUnit)
              : '—'}
          </Text>
        </View>
      </View>
    </View>
  );
}
