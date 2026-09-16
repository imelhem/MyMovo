import Ionicons from '@expo/vector-icons/Ionicons';
import { Pressable, Text, View } from 'react-native';

import type { Expense } from '@/db/expenses';
import { useAppTheme } from '@/context/settings';

type ExpenseCardProps = {
  expense: Expense;
  onPress: () => void;
};

export function ExpenseCard({ expense, onPress }: ExpenseCardProps) {
  const { palette } = useAppTheme();
  return (
    <Pressable
      accessibilityRole="button"
      onPress={onPress}
      className="flex-row items-center gap-3 rounded-2xl border border-border bg-card p-4 active:opacity-80"
    >
      <View className="h-11 w-11 items-center justify-center rounded-full bg-amber/15">
        <Ionicons name="receipt" size={20} color={palette.brand} />
      </View>
      <View className="flex-1 gap-0.5">
        <Text className="font-sans-semibold text-base text-foreground">
          {expense.title || expense.categories.join(' · ') || expense.category}
        </Text>
        <Text className="font-sans text-sm text-foreground-muted">
          {expense.title
            ? expense.categories.join(' · ')
            : expense.description || 'No description'}
        </Text>
        <Text className="font-mono text-xs text-foreground-muted">
          {expense.date}
          {expense.time ? ` · ${expense.time}` : ''}
        </Text>
      </View>
      <Text className="font-mono-semibold text-lg text-foreground">
        {expense.amount.toFixed(2)}
      </Text>
    </Pressable>
  );
}