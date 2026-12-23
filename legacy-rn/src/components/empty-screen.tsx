import { BrandText as Text } from '@/components/brand-text';
import type { ReactNode } from 'react';
import { View } from 'react-native';

type EmptyScreenProps = {
  title: string;
  description?: string;
  action?: ReactNode;
};

export function EmptyScreen({ title, description, action }: EmptyScreenProps) {
  return (
    <View className="flex-1 items-center justify-center gap-1 bg-background px-8">
      <Text className="text-center font-sans-semibold text-2xl text-foreground">
        {title}
      </Text>
      {description ? (
        <Text className="mt-2 text-center font-sans text-sm text-foreground-muted">
          {description}
        </Text>
      ) : null}
      {action ? <View className="mt-6">{action}</View> : null}
    </View>
  );
}
