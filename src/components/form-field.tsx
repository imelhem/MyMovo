import { Text, TextInput, View, type TextInputProps } from 'react-native';

import { useAppTheme } from '@/context/settings';

type FormFieldProps = TextInputProps & {
  label: string;
  hint?: string;
  error?: string;
  mono?: boolean;
  /** Emphasises the value, e.g. the total on a money form. */
  bold?: boolean;
};

export function FormField({
  label,
  hint,
  error,
  mono,
  bold,
  ...inputProps
}: FormFieldProps) {
  const { palette } = useAppTheme();
  const font = bold ? 'font-mono-bold' : mono ? 'font-mono' : 'font-sans';
  return (
    <View className="gap-1.5">
      <Text className="font-sans-medium text-sm text-foreground">{label}</Text>
      <View
        className={`flex-row items-center gap-2 rounded-2xl border bg-card px-4 py-3 ${
          error ? 'border-danger' : 'border-border'
        }`}
      >
        <TextInput
          {...inputProps}
          placeholderTextColor={palette.foregroundMuted}
          className={`flex-1 text-base text-foreground ${font}`}
        />
      </View>
      {hint ? (
        <Text className="font-sans text-xs text-foreground-muted">{hint}</Text>
      ) : null}
      {error ? (
        <Text className="font-sans text-xs text-danger">{error}</Text>
      ) : null}
    </View>
  );
}
