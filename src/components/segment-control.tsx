import { Pressable, Text, View } from 'react-native';

export type SegmentValue = 'fuel' | 'expenses';

type SegmentControlProps = {
  value: SegmentValue;
  onChange: (value: SegmentValue) => void;
};

const OPTIONS: { value: SegmentValue; label: string }[] = [
  { value: 'fuel', label: 'Fuel' },
  { value: 'expenses', label: 'Expense' },
];

export function SegmentControl({ value, onChange }: SegmentControlProps) {
  return (
    <View className="flex-row gap-1 rounded-xl bg-background-elevated p-1">
      {OPTIONS.map((option) => {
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
                  ? 'font-sans-semibold text-background'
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