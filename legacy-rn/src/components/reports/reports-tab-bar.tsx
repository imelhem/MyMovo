/**
 * Reports Center — horizontally scrolling category strip with a sliding indicator.
 *
 * WHY A SCROLLING STRIP
 * ---------------------
 * There are eight categories and every label is translated: "General,
 * Refuelling, Expenses, Income, Service, Routes, Readings, Maintenance" is
 * roughly 620pt of text, which never fits a 320pt phone. The strip therefore
 * slides horizontally, and every category is reachable by sliding it.
 *
 * WHY THE INDICATOR IS NOT A SIBLING OF THE TABS
 * ----------------------------------------------
 * The previous implementation drew the indicator in a sibling view BELOW the
 * scroll view and positioned it with the active tab's measured `x`. Those `x`
 * values are CONTENT coordinates, but the indicator was laid out in VIEWPORT
 * coordinates, so the moment the user slid the strip the underline stayed where
 * it was and pointed at the wrong category.
 *
 * The indicator is now positioned as `contentX - scrollOffset`: it is a child
 * of the hairline, it is measured in the same space as the tabs, and the
 * scroll offset is subtracted on the UI thread. The underline therefore stays
 * glued to the active category at every scroll offset, in every language, at
 * every text size.
 *
 * WHY THE HAIRLINE IS OUTSIDE THE SCROLL VIEW
 * -------------------------------------------
 * The rule under the categories has to span the whole screen, including the
 * part of it that is not covered by the strip's content. A rule drawn inside
 * the scrolling content would stop at the end of the last category.
 *
 * WHY THE POSITION IS MEASURED, NOT DERIVED
 * ------------------------------------------
 * Labels are translated and their widths differ per language, so a tab's
 * offset cannot be derived from its index. Each tab reports its own layout.
 *
 * SCROLLING THE ACTIVE CATEGORY INTO VIEW
 * ----------------------------------------
 * A deep link (`/reports?tab=maintenance`) or a category that sits off-screen
 * has to be brought into view, otherwise the strip claims a selection the user
 * cannot see. The strip scrolls only when the active category is not fully
 * visible, so tapping a category that is already on screen never moves it.
 *
 * REDUCED MOTION
 * --------------
 * The underline jump-cuts instead of sliding, and the strip jumps instead of
 * scrolling, when the OS asks for reduced motion.
 */
import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { Pressable, Text, View, type LayoutChangeEvent } from 'react-native';
import Animated, {
  Easing,
  runOnUI,
  scrollTo,
  useAnimatedRef,
  useAnimatedScrollHandler,
  useAnimatedStyle,
  useSharedValue,
  withTiming,
  type AnimatedRef,
  type SharedValue,
} from 'react-native-reanimated';

import { useAppTheme } from '@/context/settings';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { useReducedMotion } from '@/hooks/useReducedMotion';
import {
  REPORT_TABS,
  REPORT_TAB_LABEL_KEYS,
  type ReportTab,
} from '@/reports/types';

type Props = {
  value: ReportTab;
  onChange: (tab: ReportTab) => void;
};

type Rect = { x: number; width: number };

/** Height of the rule under the categories, and of the active segment. */
const INDICATOR_HEIGHT = 3;
/** How long the underline takes to travel to the next category. */
const INDICATOR_DURATION = 260;
/**
 * Horizontal inset of the strip: the first and the last category keep the same
 * breathing room from the edge of the screen.
 */
const STRIP_INSET = 16;
/** Gap kept between the active category and the edge of the screen. */
const EDGE_GAP = 8;

/**
 * Brings a category into view, but only when it is not already fully visible.
 *
 * Runs on the UI thread, because the scroll offset lives there: reading it
 * from the JS thread would give a stale value and the strip would jump for no
 * reason every time a visible category is tapped.
 */
function scrollCategoryIntoView(
  x: number,
  width: number,
  viewport: number,
  content: number,
  animated: boolean,
  scrollRef: AnimatedRef<Animated.ScrollView>,
  scrollX: SharedValue<number>,
) {
  'worklet';
  if (viewport <= 0 || content <= 0) {
    return;
  }
  const current = scrollX.value;
  const maxOffset = Math.max(0, content - viewport);

  let target = current;
  if (x - EDGE_GAP < current) {
    target = x - EDGE_GAP;
  } else if (x + width + EDGE_GAP > current + viewport) {
    target = x + width + EDGE_GAP - viewport;
  }
  target = Math.min(Math.max(target, 0), maxOffset);
  if (Math.abs(target - current) < 1) {
    return;
  }
  scrollTo(scrollRef, target, 0, animated);
}

export function ReportsTabBar({ value, onChange }: Props) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const reduceMotion = useReducedMotion();

  /** Layout of each category's touch box, in the scrolling content. */
  const [tabRects, setTabRects] = useState<Partial<Record<ReportTab, Rect>>>(
    {},
  );
  /** Layout of each category's LABEL, relative to its own touch box. */
  const [labelRects, setLabelRects] = useState<
    Partial<Record<ReportTab, Rect>>
  >({});
  /** Width of the scroll viewport. */
  const [viewportWidth, setViewportWidth] = useState(0);

  const scrollRef = useAnimatedRef<Animated.ScrollView>();
  /** Live scroll offset, kept on the UI thread. */
  const scrollX = useSharedValue(0);
  /**
   * The underline's position and width, in CONTENT coordinates. The scroll
   * offset is subtracted when the style is built, so the underline travels
   * with the category it belongs to.
   */
  const indicatorX = useSharedValue(0);
  const indicatorWidth = useSharedValue(0);
  /** True once the underline has been placed for the first time. */
  const placed = useRef(false);

  const onScroll = useAnimatedScrollHandler({
    onScroll: (event) => {
      scrollX.value = event.contentOffset.x;
    },
  });

  const onTabLayout = useCallback(
    (tab: ReportTab) => (event: LayoutChangeEvent) => {
      const { x, width } = event.nativeEvent.layout;
      setTabRects((prev) =>
        prev[tab]?.x === x && prev[tab]?.width === width
          ? prev
          : { ...prev, [tab]: { x, width } },
      );
    },
    [],
  );

  const onLabelLayout = useCallback(
    (tab: ReportTab) => (event: LayoutChangeEvent) => {
      const { x, width } = event.nativeEvent.layout;
      setLabelRects((prev) =>
        prev[tab]?.x === x && prev[tab]?.width === width
          ? prev
          : { ...prev, [tab]: { x, width } },
      );
    },
    [],
  );

  const onViewportLayout = useCallback((event: LayoutChangeEvent) => {
    const { width } = event.nativeEvent.layout;
    setViewportWidth((prev) => (prev === width ? prev : width));
  }, []);

  /**
   * Where the underline has to sit: under the LABEL of the active category,
   * not under its whole touch box, so it hugs the word.
   *
   * Both rects are required. The label rect arrives in its own layout pass,
   * and falling back to the touch box until it does would make the underline
   * visibly change width a frame later.
   */
  const active = useMemo(() => {
    const tab = tabRects[value];
    const label = labelRects[value];
    if (!tab || !label) {
      return null;
    }
    return { x: tab.x + label.x, width: label.width };
  }, [tabRects, labelRects, value]);

  /**
   * The width of the scrolling content: the last category plus the trailing
   * inset. It is the largest offset the strip can be scrolled to.
   */
  const contentExtent = useMemo(() => {
    const last = tabRects[REPORT_TABS[REPORT_TABS.length - 1]];
    if (!last) {
      return 0;
    }
    return last.x + last.width + STRIP_INSET;
  }, [tabRects]);

  useEffect(() => {
    if (!active) {
      return;
    }
    // The first placement jumps rather than slides: animating from zero would
    // visibly fly the underline in from the left edge on open.
    if (reduceMotion || !placed.current) {
      indicatorX.value = active.x;
      indicatorWidth.value = active.width;
      placed.current = true;
      return;
    }
    const easing = Easing.out(Easing.cubic);
    indicatorX.value = withTiming(active.x, {
      duration: INDICATOR_DURATION,
      easing,
    });
    indicatorWidth.value = withTiming(active.width, {
      duration: INDICATOR_DURATION,
      easing,
    });
  }, [active, reduceMotion, indicatorX, indicatorWidth]);

  /**
   * Brings the active category into view, but only when it is not already
   * fully visible — otherwise tapping a category that is on screen would
   * yank the strip around for no reason.
   */
  const scrollActiveIntoView = useCallback(() => {
    const tab = tabRects[value];
    const label = labelRects[value];
    if (!tab || !label || viewportWidth <= 0) {
      return;
    }
    runOnUI(scrollCategoryIntoView)(
      tab.x + label.x,
      tab.width,
      viewportWidth,
      contentExtent,
      !reduceMotion,
      scrollRef,
      scrollX,
    );
  }, [
    tabRects,
    labelRects,
    value,
    viewportWidth,
    contentExtent,
    reduceMotion,
    scrollRef,
    scrollX,
  ]);

  // Runs on mount, on every category change, and whenever the strip is
  // re-measured (a language change, a rotation).
  useEffect(() => {
    scrollActiveIntoView();
  }, [scrollActiveIntoView]);

  /**
   * Keyboard and screen-reader alternative to sliding: the tablist itself can
   * be moved from one category to the next without a swipe.
   */
  const onAccessibilityAction = useCallback(
    (event: { nativeEvent: { actionName: string } }) => {
      const index = REPORT_TABS.indexOf(value);
      const next =
        event.nativeEvent.actionName === 'increment' ? index + 1 : index - 1;
      if (next < 0 || next >= REPORT_TABS.length) {
        return;
      }
      onChange(REPORT_TABS[next]);
    },
    [value, onChange],
  );

  const indicatorStyle = useAnimatedStyle(() => ({
    width: indicatorWidth.value,
    transform: [{ translateX: indicatorX.value - scrollX.value }],
  }));

  return (
    <View>
      <Animated.ScrollView
        ref={scrollRef}
        horizontal
        showsHorizontalScrollIndicator={false}
        scrollEventThrottle={16}
        onLayout={onViewportLayout}
        onScroll={onScroll}
        contentContainerStyle={{
          paddingHorizontal: STRIP_INSET,
          gap: 8,
          paddingBottom: 8,
        }}
        testID="reports-category-strip"
        accessibilityRole="tablist"
        accessibilityActions={[{ name: 'increment' }, { name: 'decrement' }]}
        onAccessibilityAction={onAccessibilityAction}
      >
        {REPORT_TABS.map((tab) => {
          const selected = tab === value;
          return (
            <Pressable
              key={tab}
              accessibilityRole="tab"
              accessibilityState={{ selected }}
              accessibilityLabel={t(REPORT_TAB_LABEL_KEYS[tab])}
              onLayout={onTabLayout(tab)}
              onPress={() => onChange(tab)}
              // 44dp tall: the whole category, not just the text, is the
              // target.
              className="min-h-11 justify-center rounded-full px-4 active:opacity-70"
              style={{
                backgroundColor: selected ? palette.brand : palette.card,
              }}
            >
              <Text
                numberOfLines={1}
                onLayout={onLabelLayout(tab)}
                className={
                  selected
                    ? 'font-sans-bold text-[13px] text-on-brand'
                    : 'font-sans-medium text-[13px] text-foreground-muted'
                }
              >
                {t(REPORT_TAB_LABEL_KEYS[tab])}
              </Text>
            </Pressable>
          );
        })}
      </Animated.ScrollView>

      {/* The rule under the categories spans the whole screen; the active
          segment of it is the brand colour. */}
      <View
        style={{
          height: INDICATOR_HEIGHT,
          backgroundColor: palette.border,
          overflow: 'hidden',
        }}
      >
        <Animated.View
          pointerEvents="none"
          testID="reports-category-indicator"
          style={[
            {
              position: 'absolute',
              left: 0,
              top: 0,
              height: INDICATOR_HEIGHT,
              backgroundColor: palette.brand,
            },
            indicatorStyle,
          ]}
        />
      </View>
    </View>
  );
}
