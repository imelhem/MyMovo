import { Text, View } from 'react-native';

type EmptyScreenProps = {
  title: string;
  description?: string;
};

export function EmptyScreen({ title, description }: EmptyScreenProps) {
  return (
    <View className="flex-1 items-center justify-center gap-1 bg-background px-8">
      <Text className="font-sans-semibold text-2xl text-foreground">{title}</Text>
      {description ? (
        <Text className="mt-2 text-center font-sans text-sm text-foreground-muted">
          {description}
        </Text>
      ) : null}
    </View>
  );
}