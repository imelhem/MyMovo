import { Text, TextInput, View, type TextInputProps } from 'react-native';

import { useAppTheme } from '@/context/settings';

type FormFieldProps = TextInputProps & {
  label: string;
  hint?: string;
  error?: string;
  mono?: boolean;
};

export function FormField({
  label,
  hint,
  error,
  mono,
  ...inputProps
}: FormFieldProps) {
  const { palette } = useAppTheme();
  return (
    <View className="gap-1.5">
      <Text className="font-sans-medium text-sm text-foreground">{label}</Text>
      <TextInput
        {...inputProps}
        placeholderTextColor={palette.foregroundMuted}
        className={`rounded-2xl border bg-card px-4 py-3 text-base text-foreground ${
          mono ? 'font-mono' : 'font-sans'
        } ${error ? 'border-danger' : 'border-border'}`}
      />
      {hint ? (
        <Text className="font-sans text-xs text-foreground-muted">{hint}</Text>
      ) : null}
      {error ? <Text className="font-sans text-xs text-danger">{error}</Text> : null}
    </View>
  );
}