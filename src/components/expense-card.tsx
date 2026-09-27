import Ionicons from '@expo/vector-icons/Ionicons';
import { Pressable, Text, View } from 'react-native';

import type { Expense } from '@/db/expenses';
import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { formatMoney, formatTypeName } from '@/utils/format';

type ExpenseCardProps = {
  expense: Expense;
  onPress: () => void;
};

export function ExpenseCard({ expense, onPress }: ExpenseCardProps) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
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
          {formatTypeName(expense.categories) || expense.category}
        </Text>
        <Text className="font-sans text-sm text-foreground-muted">
          {expense.title ||
            expense.description ||
            t('maintenance.card.noDescription')}
        </Text>
        <Text className="font-mono text-xs text-foreground-muted">
          {expense.date}
          {expense.time ? ` · ${expense.time}` : ''}
        </Text>
      </View>
      <Text className="font-mono-semibold text-lg text-foreground">
        {formatMoney(expense.amount)}
      </Text>
    </Pressable>
  );
}
