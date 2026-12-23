import { Pressable, Text, View } from 'react-native';
import { VEHICLE_FUEL_TYPES } from '@/db/vehicles';
import { fuelTypeLabel } from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';
export function VehicleFuelTypeField({
  value,
  onChange,
  error,
}: {
  value: string;
  onChange: (value: string) => void;
  error?: string;
}) {
  const { t } = useAppTranslation();
  return (
    <View className="gap-1.5">
      <Text className="font-sans-medium text-sm text-foreground">
        {t('vehicles.form.fuelType')} <Text className="text-danger">*</Text>
      </Text>
      <View
        accessibilityRole="radiogroup"
        accessibilityLabel={t('vehicles.form.fuelType')}
        className="flex-row flex-wrap gap-2"
      >
        {VEHICLE_FUEL_TYPES.map((option) => {
          const active = value === option;
          return (
            <Pressable
              key={option}
              accessibilityRole="radio"
              accessibilityState={{ checked: active }}
              onPress={() => onChange(option)}
              className={`rounded-full border px-3 py-1.5 ${active ? 'border-brand bg-brand' : error ? 'border-danger bg-card' : 'border-border bg-card'}`}
            >
              <Text
                className={`text-sm ${active ? 'font-sans-semibold text-on-brand' : 'font-sans text-foreground'}`}
              >
                {fuelTypeLabel(option)}
              </Text>
            </Pressable>
          );
        })}
      </View>
      {!!error && (
        <Text
          accessibilityRole="alert"
          className="font-sans text-xs text-danger"
        >
          {error}
        </Text>
      )}
    </View>
  );
}
