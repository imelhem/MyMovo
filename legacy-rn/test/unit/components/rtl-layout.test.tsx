import { afterEach, expect, it, jest } from '@jest/globals';
import { cleanup, render } from '@testing-library/react-native';
import { useEffect } from 'react';
import type { ReactNode } from 'react';
import { StyleSheet, View, View as MockView } from 'react-native';
import { AppDirection } from '@/components/app-direction';
import { ThemeScope } from '@/components/theme-scope';
import { FormField } from '@/components/form-field';
import { MainTabsHeader } from '@/components/main-tabs-header';
import { DARK as mockPalette } from '@/lib/theme';
let mockRTL = false;
jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'android',
    select: (s: Record<string, unknown>) => s.android ?? s.default,
  },
}));
jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({
    isRTL: mockRTL,
    language: mockRTL ? 'ar' : 'en',
    t: (key: string) => key,
  }),
}));
jest.mock('@/context/settings', () => ({
  useAppTheme: () => ({ scheme: 'dark', palette: mockPalette }),
}));
jest.mock('expo-router', () => ({
  LocaleProvider: ({
    children,
    direction,
  }: {
    children: ReactNode;
    direction: string;
  }) => (
    <MockView testID="navigation" accessibilityLabel={direction}>
      {children}
    </MockView>
  ),
}));
jest.mock('react-native/Libraries/Image/Image', () => ({
  __esModule: true,
  default: 'Image',
}));
jest.mock('@expo/vector-icons/Ionicons', () => 'Icon');
jest.mock('@/components/vehicle-dropdown', () => ({
  VehicleDropdown: () => null,
}));
jest.mock('@/hooks/useDynamicType', () => ({
  useScaledFontSize: (size: number) => size,
}));
jest.mock('react-native-safe-area-context', () => ({
  useSafeAreaInsets: () => ({ top: 0, bottom: 0, left: 0, right: 0 }),
}));
afterEach(() => {
  cleanup();
  mockRTL = false;
});
it('updates content, navigation, modal scope and inputs both ways without remounting', () => {
  const mounted = jest.fn();
  function Child() {
    useEffect(() => {
      mounted();
    }, []);
    return <FormField label="Amount" />;
  }
  const tree = () => (
    <AppDirection>
      <ThemeScope>
        <Child />
      </ThemeScope>
    </AppDirection>
  );
  const ui = render(tree());
  for (const rtl of [true, false, true, false]) {
    mockRTL = rtl;
    ui.rerender(tree());
    const direction = rtl ? 'rtl' : 'ltr';
    expect(ui.getByTestId('navigation').props.accessibilityLabel).toBe(
      direction,
    );
    const root = ui
      .getByTestId('navigation')
      .findAllByType(View)
      .find(
        (node) =>
          Array.isArray(node.props.style) &&
          node.props.style.some(
            (style: { direction?: string }) => style?.direction === direction,
          ),
      );
    expect(root).toBeTruthy();
    expect(ui.getByLabelText('Amount').props.textAlign).toBe(
      rtl ? 'right' : 'left',
    );
    expect(
      StyleSheet.flatten(
        ui.UNSAFE_getByType(ThemeScope).findByType(View).props.style,
      ).direction,
    ).toBe(direction);
  }
  expect(mounted).toHaveBeenCalledTimes(1);
});
it('keeps the brand spelling isolated and aligns the header to the selected direction', () => {
  const tree = () => (
    <MainTabsHeader
      vehicles={[]}
      selectedId={null}
      onSelectVehicle={() => {}}
      title="Garage"
      actions={<View testID="header-action" />}
    />
  );
  const ui = render(tree());
  for (const rtl of [true, false]) {
    mockRTL = rtl;
    ui.rerender(tree());
    expect(ui.getByTestId('app-header')).toHaveStyle({
      direction: rtl ? 'rtl' : 'ltr',
    });
    const row = ui.getByTestId('app-header-row');
    expect(row).toHaveStyle({ flexDirection: 'row' });
    const children = row.children as {
      props: { testID?: string; source?: unknown };
    }[];
    expect(children[0].props.source).toBeTruthy();
    expect(children[children.length - 1].props.testID).toBe('header-action');
    expect(ui.getByText('Garage')).toHaveStyle({
      textAlign: rtl ? 'right' : 'left',
    });
    expect(ui.getByText('my')).toBeTruthy();
    expect(ui.getByText('Movo')).toBeTruthy();
  }
});
