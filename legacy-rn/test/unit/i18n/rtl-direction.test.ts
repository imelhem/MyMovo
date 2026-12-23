import { beforeEach, expect, it, jest } from '@jest/globals';
import { I18nManager, Platform } from 'react-native';
import { applyRtl, setAppLanguage } from '@/i18n/languageService';
import { layoutDirectionProps } from '@/i18n/layoutDirection';
jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    select: (s: Record<string, unknown>) => s.android ?? s.default,
  },
}));
jest.mock('react-native/Libraries/ReactNative/I18nManager', () => ({
  __esModule: true,
  default: { isRTL: false, allowRTL: jest.fn(), forceRTL: jest.fn() },
}));
jest.mock('expo-localization', () => ({
  getLocales: () => [{ languageTag: 'en-US' }],
}));
beforeEach(() => {
  jest.clearAllMocks();
});
it('clears the saved forced RTL preference even when the runtime flag stays LTR', () => {
  applyRtl('ar');
  applyRtl('en');
  applyRtl('ar');
  expect(I18nManager.forceRTL).toHaveBeenNthCalledWith(1, true);
  expect(I18nManager.forceRTL).toHaveBeenNthCalledWith(2, false);
  expect(I18nManager.forceRTL).toHaveBeenNthCalledWith(3, true);
  expect(I18nManager.allowRTL).toHaveBeenNthCalledWith(2, false);
});
it('serializes rapid language requests and ends in the last requested direction', async () => {
  await Promise.all([
    setAppLanguage('ar'),
    setAppLanguage('en'),
    setAppLanguage('ar'),
    setAppLanguage('es'),
  ]);
  expect(I18nManager.forceRTL).toHaveBeenLastCalledWith(false);
  expect(I18nManager.allowRTL).toHaveBeenLastCalledWith(false);
});
it('explicitly sets content direction in both directions instead of leaving stale styles', () => {
  expect(layoutDirectionProps(true, 'ar').style.direction).toBe('rtl');
  expect(layoutDirectionProps(false, 'en').style.direction).toBe('ltr');
});

it('updates both web document direction and the root locale context back to LTR', () => {
  const descriptor = Object.getOwnPropertyDescriptor(globalThis, 'document');
  const previousOS = Platform.OS;
  const documentMock = { documentElement: { dir: 'ltr', lang: 'en' } };
  Object.defineProperty(globalThis, 'document', {
    value: documentMock,
    configurable: true,
  });
  Object.defineProperty(Platform, 'OS', { value: 'web', configurable: true });
  try {
    applyRtl('ar');
    expect(documentMock.documentElement).toEqual({ dir: 'rtl', lang: 'ar' });
    expect(layoutDirectionProps(true, 'ar')).toMatchObject({
      dir: 'rtl',
      lang: 'ar',
    });
    applyRtl('en');
    expect(documentMock.documentElement).toEqual({ dir: 'ltr', lang: 'en' });
    expect(layoutDirectionProps(false, 'en')).toMatchObject({
      dir: 'ltr',
      lang: 'en',
    });
  } finally {
    if (descriptor) Object.defineProperty(globalThis, 'document', descriptor);
    else Reflect.deleteProperty(globalThis, 'document');
    Object.defineProperty(Platform, 'OS', {
      value: previousOS,
      configurable: true,
    });
  }
});
