import { Pressable, Text, View } from 'react-native';

import { useAppTranslation } from '@/i18n/useAppTranslation';

export type SegmentValue = 'fuel' | 'expenses';

type SegmentControlProps = {
  value: SegmentValue;
  onChange: (value: SegmentValue) => void;
};

export function SegmentControl({ value, onChange }: SegmentControlProps) {
  const { t } = useAppTranslation();
  const options: { value: SegmentValue; label: string }[] = [
    { value: 'fuel', label: t('maintenance.quickLog.fuel') },
    { value: 'expenses', label: t('maintenance.quickLog.expense') },
  ];
  return (
    <View className="flex-row gap-1 rounded-xl bg-background-elevated p-1">
      {options.map((option) => {
        const active = option.value === value;
        return (
          <Pressable
            key={option.value}
            accessibilityRole="tab"
            accessibilityState={{ selected: active }}
            onPress={() => onChange(option.value)}
            className={`flex-1 rounded-lg py-2 ${active ? 'bg-brand' : ''}`}
          >
            <Text
              className={`text-center text-sm ${
                active
                  ? 'font-sans-semibold text-on-brand'
                  : 'font-sans text-foreground-muted'
              }`}
            >
              {option.label}
            </Text>
          </Pressable>
        );
      })}
    </View>
  );
}