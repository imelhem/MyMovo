import { inputSurface } from '@/lib/input-surface';
import { useId } from 'react';
import {
  Platform,
  Text,
  TextInput,
  View,
  type TextInputProps,
} from 'react-native';

import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';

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
  const id = useId();
  const webDescription =
    Platform.OS === 'web'
      ? {
          'aria-describedby':
            [hint && `${id}-hint`, error && `${id}-error`]
              .filter(Boolean)
              .join(' ') || undefined,
          'aria-invalid': !!error,
        }
      : {};
  const font = bold ? 'font-mono-bold' : mono ? 'font-mono' : 'font-sans';
  const { isRTL } = useAppTranslation();
  const disabled =
    inputProps.editable === false || inputProps.readOnly === true;
  return (
    <View className="gap-1.5">
      <Text className="font-sans-semibold text-[11px] uppercase tracking-wider text-foreground-muted">
        {label}
      </Text>
      <View
        style={{
          backgroundColor: disabled ? palette.backgroundElevated : palette.card,
        }}
        className={`flex-row items-center gap-2 rounded-xl border px-4 py-3 ${inputSurface(error, disabled)}`}
      >
        <TextInput
          {...inputProps}
          {...webDescription}
          accessibilityLabel={inputProps.accessibilityLabel ?? label}
          accessibilityHint={
            inputProps.accessibilityHint ??
            [hint, error].filter(Boolean).join('. ')
          }
          underlineColorAndroid="transparent"
          placeholderTextColor={palette.foregroundMuted}
          textAlign={inputProps.textAlign ?? (isRTL ? 'right' : 'left')}
          style={[
            inputProps.style,
            {
              writingDirection: isRTL ? 'rtl' : 'ltr',
              textAlign: inputProps.textAlign ?? (isRTL ? 'right' : 'left'),
            },
          ]}
          className={`min-h-6 flex-1 text-base ${disabled ? 'text-foreground-muted' : 'text-foreground'} ${font}`}
        />
      </View>
      {hint ? (
        <Text
          nativeID={`${id}-hint`}
          className="font-sans text-xs text-foreground-muted"
        >
          {hint}
        </Text>
      ) : null}
      {error ? (
        <Text
          nativeID={`${id}-error`}
          accessibilityRole="alert"
          className="font-sans text-xs text-foreground"
        >
          {error}
        </Text>
      ) : null}
    </View>
  );
}
