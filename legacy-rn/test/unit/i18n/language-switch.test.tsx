import { beforeAll, expect, it, jest } from '@jest/globals';
import { act, renderHook } from '@testing-library/react-native';
import { initI18n } from '@/i18n';
import { useAppTranslation } from '@/i18n/useAppTranslation';
jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    select: (s: Record<string, unknown>) => s.android ?? s.default,
  },
}));
jest.mock('expo-localization', () => ({
  getLocales: () => [{ languageTag: 'en-US' }],
}));
beforeAll(async () => {
  await initI18n();
});
it('keeps translations and direction synchronized on repeated changes', async () => {
  const hook = renderHook(() => useAppTranslation());
  for (const language of ['ar', 'en', 'ar', 'es', 'en'] as const) {
    await act(async () => {
      await hook.result.current.changeLanguage(language);
    });
    expect(hook.result.current.language).toBe(language);
    expect(hook.result.current.isRTL).toBe(language === 'ar');
    expect(hook.result.current.t('settings.title')).not.toBe('settings.title');
  }
  hook.unmount();
});
