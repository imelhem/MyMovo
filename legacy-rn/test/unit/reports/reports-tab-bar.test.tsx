import { act, fireEvent, render } from '@testing-library/react-native';

import { ReportsTabBar } from '@/components/reports/reports-tab-bar';
import { REPORT_TABS, REPORT_TAB_LABEL_KEYS } from '@/reports/types';

/**
 * The category strip of the Reports Center.
 *
 * WHAT THIS PINS
 * --------------
 * 1. Every category is rendered. Eight translated labels do not fit a phone,
 *    so the strip slides horizontally — the regression this guards against is
 *    a category that exists in the data but is never offered.
 * 2. The underline is positioned in CONTENT coordinates and the scroll offset
 *    is subtracted from it. It used to be positioned with the tab's content x
 *    but laid out in viewport coordinates, so the moment the user slid the
 *    strip the underline pointed at the wrong category.
 * 3. Only the active category is announced as selected.
 */

/**
 * `Platform` is a native module and is unavailable in the jest environment;
 * without it, `ScrollView` cannot even be required. Same mock the
 * dynamic-type suite uses.
 */
jest.mock('react-native/Libraries/Utilities/Platform', () => ({
  __esModule: true,
  default: {
    OS: 'ios',
    isTV: false,
    Version: 30,
    isTesting: true,
    select: (spec: Record<string, unknown>) =>
      spec.ios ?? spec.native ?? spec.default,
  },
}));

/**
 * Reanimated is mocked rather than run: the strip animates on the UI thread,
 * and there is nothing in this test to assert about a frame of a transition.
 * The mock keeps the shared-value API real enough for the component to run
 * its own logic.
 */
jest.mock('react-native-reanimated', () => {
  // eslint-disable-next-line @typescript-eslint/no-require-imports
  const React = require('react') as typeof import('react');
  const identity = (t: number) => t;
  /**
   * Every shared value notifies the animated styles when it changes, which is
   * what the real library does on the UI thread: a style that reads a shared
   * value has to be rebuilt when that value moves.
   */
  const subscribers = new Set<() => void>();
  /**
   * The host components are resolved lazily, with getters. This factory runs
   * while `react-native` is still initialising, so touching `require('react-
   * native').View` here would read a half-built module.
   */
  return {
    __esModule: true,
    default: {
      get View() {
        // eslint-disable-next-line @typescript-eslint/no-require-imports
        return require('react-native').View;
      },
      get Text() {
        // eslint-disable-next-line @typescript-eslint/no-require-imports
        return require('react-native').Text;
      },
      get ScrollView() {
        // eslint-disable-next-line @typescript-eslint/no-require-imports
        return require('react-native').ScrollView;
      },
      createAnimatedComponent: (component: unknown) => component,
    },
    Easing: {
      linear: identity,
      ease: identity,
      cubic: identity,
      in: identity,
      out: identity,
      inOut: identity,
    },
    useSharedValue: (initial: unknown) => {
      const ref = React.useRef<{ value: unknown } | null>(null);
      if (ref.current === null) {
        let current = initial;
        ref.current = {
          get value() {
            return current;
          },
          set value(next: unknown) {
            current = next;
            subscribers.forEach((notify) => notify());
          },
        };
      }
      return ref.current;
    },
    useAnimatedStyle: (factory: () => unknown) => {
      const [, redraw] = React.useReducer((count: number) => count + 1, 0);
      React.useEffect(() => {
        subscribers.add(redraw);
        return () => {
          subscribers.delete(redraw);
        };
      }, []);
      return factory();
    },
    useAnimatedRef: () => React.useRef(null),
    useAnimatedScrollHandler:
      (handlers: { onScroll?: (event: unknown) => void }) => (event: unknown) =>
        handlers.onScroll?.({
          contentOffset:
            (event as { nativeEvent?: { contentOffset?: unknown } })
              ?.nativeEvent?.contentOffset ?? (event as { contentOffset?: unknown })
              ?.contentOffset,
        }),
    withTiming: (toValue: unknown) => toValue,
    runOnUI: (fn: (...args: unknown[]) => void) => fn,
    scrollTo: () => {},
  };
});

const mockLabels: Record<string, string> = {
  'reports.tabs.general': 'General',
  'reports.tabs.refueling': 'Refuelling',
  'reports.tabs.expense': 'Expenses',
  'reports.tabs.income': 'Income',
  'reports.tabs.service': 'Service',
  'reports.tabs.route': 'Routes',
  'reports.tabs.reading': 'Readings',
  'reports.tabs.maintenance': 'Maintenance',
};

jest.mock('@/context/settings', () => ({
  useAppTheme: () => ({
    scheme: 'light',
    isDark: false,
    palette: {
      background: '#EFF6FF',
      backgroundElevated: '#DBEAFE',
      card: '#FFFFFF',
      border: '#BFDBFE',
      foreground: '#1E40AF',
      foregroundMuted: '#475569',
      brand: '#2563EB',
      teal: '#0FA397',
      danger: '#E5484D',
      live: '#1FA35C',
      amber: '#EA580C',
      slate: '#64748B',
      onBrand: '#FFFFFF',
    },
  }),
}));

jest.mock('@/i18n/useAppTranslation', () => ({
  useAppTranslation: () => ({
    t: (key: string) => mockLabels[key] ?? key,
    currentLanguage: 'en',
    isRTL: false,
    changeLanguage: jest.fn(),
    language: 'en',
  }),
}));

jest.mock('@/hooks/useReducedMotion', () => ({
  useReducedMotion: () => false,
}));

function renderStrip(value: (typeof REPORT_TABS)[number] = 'general') {
  const onChange = jest.fn();
  const view = render(<ReportsTabBar value={value} onChange={onChange} />);
  return { ...view, onChange };
}

/**
 * The test renderer performs no layout, so the strip is told where its
 * categories are. The numbers mirror a real 320pt phone: a 16pt inset, then
 * a category whose touch box starts 12pt into its own padding.
 */
function layoutCategory(
  category: { props: Record<string, unknown> },
  label: { props: Record<string, unknown> },
  x: number,
  categoryWidth: number,
  labelWidth: number,
) {
  const fire = (
    element: { props: Record<string, unknown> },
    layout: { x: number; y: number; width: number; height: number },
  ) => {
    const handler = element.props.onLayout as
      | ((event: unknown) => void)
      | undefined;
    handler?.({ nativeEvent: { layout } });
  };
  act(() => {
    fire(category, { x, y: 0, width: categoryWidth, height: 44 });
    fire(label, { x: 12, y: 0, width: labelWidth, height: 15.5 });
  });
}

/** The indicator's style is a base style plus the animated one. */
function indicatorStyleOf(element: { props: Record<string, unknown> }) {
  const style = element.props.style as Record<string, unknown>[];
  return Object.assign({}, ...style) as {
    width: number;
    transform: { translateX: number }[];
  };
}

describe('ReportsTabBar', () => {
  it('offers every report category, so all of them are reachable by sliding', () => {
    const { getByText } = renderStrip();

    for (const tab of REPORT_TABS) {
      expect(getByText(mockLabels[REPORT_TAB_LABEL_KEYS[tab]])).toBeTruthy();
    }
  });

  it('slides horizontally, because the categories do not fit one screen', () => {
    const { getByTestId } = renderStrip();
    const strip = getByTestId('reports-category-strip');

    expect(strip.props.horizontal).toBe(true);
  });

  it('underlines the active category in content coordinates', () => {
    const { getByLabelText, getByText, getByTestId } = renderStrip('general');

    layoutCategory(getByLabelText('General'), getByText('General'), 16, 70, 46);

    const indicator = getByTestId('reports-category-indicator');
    const style = indicatorStyleOf(indicator);

    // The label sits 12pt into the category's own padding, and the category
    // itself starts after the strip's 16pt inset.
    expect(style.width).toBe(46);
    expect(style.transform[0].translateX).toBe(28);
  });

  it('moves the underline with the strip, so it never points at the wrong category', () => {
    const { getByLabelText, getByText, getByTestId } = renderStrip('general');

    layoutCategory(getByLabelText('General'), getByText('General'), 16, 70, 46);

    const strip = getByTestId('reports-category-strip');
    act(() => {
      strip.props.onScroll?.({
        nativeEvent: { contentOffset: { x: 100, y: 0 } },
      });
    });

    const indicator = getByTestId('reports-category-indicator');
    const style = indicatorStyleOf(indicator);

    // The content did not move; the viewport did. The underline has to follow.
    expect(style.transform[0].translateX).toBe(28 - 100);
  });

  it('marks only the active category as selected', () => {
    const { getByLabelText } = renderStrip('refueling');

    expect(
      getByLabelText('Refuelling').props.accessibilityState.selected,
    ).toBe(true);
    expect(getByLabelText('General').props.accessibilityState.selected).toBe(
      false,
    );
    expect(
      getByLabelText('Maintenance').props.accessibilityState.selected,
    ).toBe(false);
  });

  it('reports the category that was tapped', () => {
    const { getByText, onChange } = renderStrip();

    fireEvent.press(getByText('Maintenance'));

    expect(onChange).toHaveBeenCalledWith('maintenance');
  });
});
