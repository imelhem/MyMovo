import { BrandText as Text } from '@/components/brand-text';
import { useRouter, type Href } from 'expo-router';
import type { ReactNode } from 'react';
import { View } from 'react-native';

import { HeaderIconButton } from '@/components/header-icon-button';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import type { Vehicle } from '@/db/vehicles';
import { useScaledFontSize } from '@/hooks/useDynamicType';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type ScreenHeaderProps = {
  /**
   * Visible screen title, rendered as a heading. Omit it when the surrounding
   * chrome already names the screen.
   */
  title?: string;
  /**
   * Accessible name for the screen. Rendered as a visually hidden heading when
   * there is no visible title, so screen-reader users keep the page context.
   */
  screenLabel?: string;
  /** Optional second line under the title. */
  subtitle?: string;
  /**
   * Route to return to when the back button is pressed.
   *
   * Providing it renders the standard back button in the leading slot.
   */
  backTo?: Href;
  /** Vehicle list for the header pill. Omit it when the screen has none. */
  vehicles?: Vehicle[];
  selectedId?: number | null;
  onSelectVehicle?: (id: number) => void;
  /** Custom node before the title. */
  leading?: ReactNode;
  /** Trailing controls, rendered after the vehicle pill. */
  actions?: ReactNode;
};

/**
 * The one header used by every screen in the app.
 *
 * Layout, left to right: back button, title (+ subtitle), vehicle pill,
 * trailing actions. The back button, the title typography, the touch target
 * size and the navigation behaviour are identical on every screen, so no
 * sub-screen has to reinvent them.
 */
export function ScreenHeader({
  title,
  screenLabel,
  subtitle,
  backTo,
  vehicles,
  selectedId,
  onSelectVehicle,
  leading,
  actions,
}: ScreenHeaderProps) {
  const router = useRouter();
  const { t, isRTL } = useAppTranslation();
  const titleSize = useScaledFontSize(24, { max: 28 });
  const subtitleSize = useScaledFontSize(12, { max: 15 });

  const showVehiclePill = Boolean(
    vehicles &&
    onSelectVehicle &&
    vehicles.some((vehicle) => vehicle.id === selectedId),
  );
  const hasLeading = Boolean(backTo || leading);
  const hasTrailing = Boolean(actions);
  const hasVisibleContent = Boolean(title || hasLeading || hasTrailing);

  function goBack() {
    if (router.canGoBack()) {
      router.back();
    } else {
      router.replace(backTo ?? '/settings');
    }
  }

  return (
    <>
      {screenLabel && !title ? (
        // Visually hidden, but still a heading for screen readers: the screen
        // must never lose its name just because the visible title was removed.
        <Text
          accessibilityRole="header"
          style={{
            position: 'absolute',
            width: 1,
            height: 1,
            opacity: 0,
            overflow: 'hidden',
          }}
        >
          {screenLabel}
        </Text>
      ) : null}
      {hasVisibleContent ? (
        <View className="flex-row items-center gap-2 pb-2 pt-4">
          {backTo ? (
            <HeaderIconButton
              icon={isRTL ? 'chevron-forward' : 'chevron-back'}
              accessibilityLabel={t('common.back')}
              onPress={goBack}
            />
          ) : null}
          {leading}
          {title ? (
            <View className="flex-1">
              <Text
                accessibilityRole="header"
                numberOfLines={1}
                style={{
                  fontSize: titleSize,
                  textAlign: isRTL ? 'right' : 'left',
                }}
                className="font-sans-bold text-foreground"
              >
                {title}
              </Text>
              {subtitle ? (
                <Text
                  numberOfLines={2}
                  style={{
                    fontSize: subtitleSize,
                    textAlign: isRTL ? 'right' : 'left',
                  }}
                  className="font-sans text-foreground-muted"
                >
                  {subtitle}
                </Text>
              ) : null}
            </View>
          ) : hasTrailing ? (
            // Keeps the trailing controls pushed to the far edge even when
            // there is no title to fill the space.
            <View className="flex-1" />
          ) : null}
          {actions}
        </View>
      ) : null}
      {showVehiclePill ? (
        <View className="pb-3">
          {showVehiclePill && vehicles && onSelectVehicle ? (
            <VehicleDropdown
              vehicles={vehicles}
              selectedId={selectedId ?? null}
              onSelect={onSelectVehicle}
            />
          ) : null}
        </View>
      ) : null}
    </>
  );
}
