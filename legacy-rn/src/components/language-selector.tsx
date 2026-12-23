/**
 * Reusable language selector. Renders every supported language with its
 * native name, marks the active language, and switches through the
 * centralized `useAppTranslation()` hook (persisted to AsyncStorage,
 * mirrored into app settings, native RTL applied).
 *
 * Must be rendered inside `SettingsProvider` (app-wide, always present).
 */
import Ionicons from '@expo/vector-icons/Ionicons';
import { Text, View } from 'react-native';

import { useAppSettings, useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { getCurrentLanguage } from '@/i18n/languageService';
import { RadioPressable } from '@/components/radio-pressable';
import {
  LANGUAGE_NAMES,
  SUPPORTED_LANGUAGES,
  isRtlLanguage,
  type SupportedLanguage,
} from '@/i18n/types';

const LANGUAGE_SUBLABELS: Record<SupportedLanguage, string> = {
  en: 'English',
  es: 'Spanish',
  ar: 'Arabic · RTL',
  ru: 'Russian',
};

export function LanguageSelector() {
  const { t, currentLanguage, changeLanguage } = useAppTranslation();
  const { palette } = useAppTheme();
  const { update } = useAppSettings();

  async function select(language: SupportedLanguage) {
    // A click on the currently displayed language may cancel a queued change.
    // Do not drop it merely because the earlier request has not rendered yet.
    await changeLanguage(language);
    if (getCurrentLanguage() !== language) return;
    // Mirror into the SQLite settings row for legacy compatibility.
    // AsyncStorage (`app_language`) remains the source of truth.
    try {
      await update({ language });
    } catch {
      // Settings DB unavailable — AsyncStorage choice still applies.
    }
  }

  return (
    <View
      accessibilityRole="radiogroup"
      accessibilityLabel={t('settings.language.select')}
    >
      {SUPPORTED_LANGUAGES.map((language) => {
        const active = language === currentLanguage;
        return (
          <RadioPressable
            key={language}
            checked={active}
            accessibilityLabel={LANGUAGE_NAMES[language]}
            onPress={() => void select(language)}
            className="flex-row items-center gap-3 rounded-2xl px-2 py-3 active:opacity-70"
          >
            <View
              className={`h-9 w-9 items-center justify-center rounded-full ${
                active ? 'bg-amber/20' : 'bg-background-elevated'
              }`}
            >
              <Ionicons
                name={active ? 'checkmark' : 'globe-outline'}
                size={18}
                color={active ? palette.brand : palette.foregroundMuted}
              />
            </View>
            <View className="flex-1">
              <Text
                className={`font-sans text-base ${
                  active
                    ? 'font-sans-semibold text-foreground'
                    : 'text-foreground'
                }`}
              >
                {LANGUAGE_NAMES[language]}
              </Text>
              <Text className="font-sans text-sm text-foreground-muted">
                {LANGUAGE_SUBLABELS[language]}
              </Text>
            </View>
            {isRtlLanguage(language) ? (
              <View className="rounded-full bg-background-elevated px-2 py-0.5">
                <Text className="font-sans-medium text-xs text-foreground-muted">
                  RTL
                </Text>
              </View>
            ) : null}
          </RadioPressable>
        );
      })}
    </View>
  );
}
