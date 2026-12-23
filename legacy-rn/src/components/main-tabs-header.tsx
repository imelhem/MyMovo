import { AppBrandTitle } from '@/components/app-brand-title';
import { BrandText as Text } from '@/components/brand-text';
import Ionicons from '@expo/vector-icons/Ionicons';
import type { ReactNode } from 'react';
import { Image, Pressable, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

import { VehicleDropdown } from '@/components/vehicle-dropdown';
import { useAppTheme } from '@/context/settings';
import type { Vehicle } from '@/db/vehicles';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { layoutDirectionProps } from '@/i18n/layoutDirection';

type MainTabsHeaderProps = {
  vehicles?: Vehicle[];
  selectedId?: number | null;
  onSelectVehicle?: (id: number) => void;
  actions?: ReactNode;
  title?: string;
  vehicleAccessory?: ReactNode;
  showVehicleSelector?: boolean;
};

export function MainTabsHeader({
  vehicles = [],
  selectedId = null,
  onSelectVehicle,
  actions,
  title,
  vehicleAccessory,
  showVehicleSelector = true,
}: MainTabsHeaderProps) {
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
  const insets = useSafeAreaInsets();
  const { style: directionStyle, ...locale } = layoutDirectionProps(isRTL);

  const showVehiclePill = Boolean(
    vehicles && vehicles.some((vehicle) => vehicle.id === selectedId),
  );

  return (
    <View
      {...locale}
      testID="app-header"
      style={[
        directionStyle,
        {
          paddingTop: insets.top,
          backgroundColor: palette.background,
        },
      ]}
    >
      {/* Row follows the locale direction: logo, identity, then actions. */}
      <View
        testID="app-header-row"
        style={{ flexDirection: 'row' }}
        className="items-center gap-3 px-4 py-3"
      >
        <Image
          source={require('../../assets/images/mymovo-icon.png')}
          style={{ width: 36, height: 36 }}
        />
        <View className="min-w-0 flex-1">
          <AppBrandTitle
            style={{ textAlign: isRTL ? 'right' : 'left' }}
            className="font-sans text-sm text-foreground"
          />
          <Text
            style={{ textAlign: isRTL ? 'right' : 'left' }}
            accessibilityRole="header"
            className="font-sans-semibold text-xl text-foreground"
          >
            {title ?? t('vehicles.garage')}
          </Text>
        </View>
        {actions}
      </View>
      {showVehiclePill && showVehicleSelector && onSelectVehicle ? (
        <View
          className="mx-4 mb-3 flex-row items-center gap-2"
          style={{
            flexDirection: 'row',
          }}
        >
          <View style={{ flex: 1 }}>
            <VehicleDropdown
              vehicles={vehicles}
              selectedId={selectedId}
              onSelect={onSelectVehicle}
              compact
            />
          </View>
          {vehicleAccessory}
        </View>
      ) : null}
    </View>
  );
}

type HeaderIconActionProps = {
  icon: keyof typeof Ionicons.glyphMap;
  accessibilityLabel: string;
  onPress: () => void;
  color?: string;
};

export function MainTabsHeaderIcon({
  icon,
  accessibilityLabel,
  onPress,
  color,
}: HeaderIconActionProps) {
  const { palette } = useAppTheme();
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={accessibilityLabel}
      onPress={onPress}
      hitSlop={8}
      className="h-10 w-10 items-center justify-center rounded-xl bg-background-elevated active:opacity-70"
    >
      <Ionicons name={icon} size={20} color={color ?? palette.foreground} />
    </Pressable>
  );
}
