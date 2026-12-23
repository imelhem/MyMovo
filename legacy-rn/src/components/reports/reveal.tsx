/**
 * Reports Center — staggered entrance for the sections of a report.
 *
 * WHY A SHARED PROGRESS VALUE
 * ---------------------------
 * Every section of a report reveals itself with the SAME animation, offset by
 * its position, so one animated value drives all of them: each section maps
 * its own window of that value onto "hidden" -> "shown". One value means one
 * animation to cancel, one clock, and no per-card timers.
 *
 * The windows overlap, so the sections arrive in a short cascade instead of
 * one after another — the last section is fully visible by the time the
 * progress reaches 1, whatever the number of sections.
 *
 * The animation itself lives in the screen (`src/app/(tabs)/reports.tsx`),
 * because that is where the trigger is: a new category, or the first report
 * of the session.
 */
import type { ReactNode } from 'react';
import { Animated } from 'react-native';

type Props = {
  /** Shared 0 -> 1 progress of the current report's entrance. */
  progress: Animated.Value;
  /** Position of this section in the cascade. */
  index: number;
  /** How many sections are in the cascade. */
  total: number;
  children: ReactNode;
};

/** Share of the progress each section's window occupies. */
const WINDOW = 0.5;

export function Reveal({ progress, index, total, children }: Props) {
  const start = total <= 1 ? 0 : (index / total) * WINDOW;
  const end = start + WINDOW;

  return (
    <Animated.View
      style={{
        opacity: progress.interpolate({
          inputRange: [start, end],
          outputRange: [0, 1],
          extrapolate: 'clamp',
        }),
        transform: [
          {
            translateY: progress.interpolate({
              inputRange: [start, end],
              outputRange: [12, 0],
              extrapolate: 'clamp',
            }),
          },
        ],
      }}
    >
      {children}
    </Animated.View>
  );
}
