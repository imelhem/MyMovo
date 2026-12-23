import Ionicons from '@expo/vector-icons/Ionicons';
import { Pressable, Text, View } from 'react-native';

import type { FuelLog } from '@/db/fuelLogs';
import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import type { OdometerUnit } from '@/db/settings';
import type { Palette } from '@/lib/theme';
import {
  convertLiters,
  convertPricePerFillUnit,
  fillUnitSuffix,
  formatKm,
  formatMoney,
  formatPrice,
  fuelTypeLabel,
} from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { useScaledFontSize } from '@/hooks/useDynamicType';

function fuelTypeIcon(
  fuelType: string | null,
  palette: Palette,
): {
  name: keyof typeof Ionicons.glyphMap;
  color: string;
} {
  switch (fuelType) {
    case 'Electric':
      return { name: 'flash', color: palette.teal };
    case 'Diesel':
      return { name: 'water', color: palette.foregroundMuted };
    case 'Hybrid':
      return { name: 'leaf', color: palette.teal };
    case 'LPG':
      return { name: 'flame', color: palette.brand };
    case 'Gasoline':
    default:
      return { name: 'water', color: palette.slate };
  }
}

type FuelLogCardProps = {
  log: FuelLog;
  unit?: OdometerUnit;
  onPress: () => void;
};

export function FuelLogCard({ log, unit, onPress }: FuelLogCardProps) {
  useSettingsSnapshot();
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  
  // Dynamic Type scaled font sizes
  const headlineSize = useScaledFontSize(16, { max: 20 }); // base -> lg max
  const detailSize = useScaledFontSize(11, { max: 13 }); // xs -> sm max
  const costSize = useScaledFontSize(18, { max: 22 }); // lg -> xl max
  const iconContainerSize = 44; // meets 44pt minimum touch target
  const iconSize = 20;

  const icon = fuelTypeIcon(log.fuelType, palette);
  const pricePerLiter =
    log.pricePerLiter != null
      ? formatPrice(convertPricePerFillUnit(log.pricePerLiter))
      : null;
  const isCharge = log.fuelType === 'Electric';
  const typeLabels: Record<string, string> = {
    slow: t('maintenance.fuelForm.chargingSlow'),
    fast: t('maintenance.fuelForm.chargingFast'),
    rapid: t('maintenance.fuelForm.chargingRapid'),
    ultra_rapid: t('maintenance.fuelForm.chargingUltra'),
  };
  // Named after the fuel type that was logged; the station stays as context.
  const fuelName = fuelTypeLabel(log.fuelType);
  const headline =
    fuelName ||
    log.chargingStation ||
    log.station ||
    t('maintenance.card.fuelStop');
  const showStation =
    log.station != null && log.station !== log.fuelType
      ? ` · ${log.station}`
      : isCharge && log.chargingStation != null
        ? ` · ${log.chargingStation}`
        : '';

  return (
    <Pressable
      accessibilityRole="button"
      onPress={onPress}
      className="flex-row items-center gap-3 rounded-2xl border border-border bg-card p-4 active:opacity-80"
    >
      <View
        className="items-center justify-center rounded-full"
        style={{
          width: iconContainerSize,
          height: iconContainerSize,
          backgroundColor: `${icon.color}1F`,
        }}
      >
        <Ionicons name={icon.name} size={iconSize} color={icon.color} />
      </View>
      <View className="flex-1 gap-0.5">
        <Text style={{ fontSize: headlineSize }} className="font-sans-semibold text-foreground">
          {headline}
        </Text>
        <Text style={{ fontSize: detailSize }} className="font-mono text-foreground-muted">
          {isCharge
            ? `${log.chargingKwh != null ? `${log.chargingKwh} kWh` : t('maintenance.card.electricCharge')}${log.chargingType ? ` · ${typeLabels[log.chargingType] ?? log.chargingType}` : ''}${log.chargingLocation ? ` · ${log.chargingLocation === 'home' ? t('maintenance.logView.locationHome') : t('maintenance.logView.locationPublic')}` : ''}`
            : `${convertLiters(log.liters).toFixed(2)} ${fillUnitSuffix()}${showStation}`}
          {!isCharge && pricePerLiter
            ? ` · ${pricePerLiter}/${fillUnitSuffix()}`
            : ''}
          {isCharge && log.chargingSpeedKw ? ` · ${log.chargingSpeedKw}kW` : ''}
          {isCharge && log.chargingCostPerKwh
            ? ` · ${formatMoney(log.chargingCostPerKwh)}/kWh`
            : ''}
        </Text>
        <Text style={{ fontSize: detailSize }} className="font-mono text-foreground-muted">
          {log.odometer != null ? `${formatKm(log.odometer, unit)} · ` : ''}
          {log.date}
          {log.time ? ` · ${log.time}` : ''}
          {log.fullTank ? ` · ${t('maintenance.card.fullTank')}` : ''}
        </Text>
      </View>
      <Text style={{ fontSize: costSize }} className="font-mono-semibold text-foreground">
        {formatMoney(log.cost)}
      </Text>
    </Pressable>
  );
}