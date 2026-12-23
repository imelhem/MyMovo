import { useNavigation } from 'expo-router';
import { useEffect } from 'react';

/**
 * Keeps the current screen as the ONLY entry in its stack.
 *
 * The maintenance screens (Service history, Drivers, Reminder settings) live
 * in a Stack inside the "maintenance" tab, and they are also reachable from
 * Settings. Opening one of them used to leave the previously visited siblings
 * in that stack, so pressing back could land on a screen the user had left
 * long ago — "Service history -> back -> Drivers" — instead of the screen the
 * user actually came from.
 *
 * The surviving route keeps its key, so the screen is NOT remounted: no data
 * is reloaded and there is no visible flash.
 *
 * @param enabled Only reset when the screen was opened from Settings. The
 * drill-downs between the maintenance screens (Service history -> Drivers)
 * must keep the stack intact, because there back genuinely means "the screen
 * I came from".
 */
export function useResetStackOnEntry(enabled: boolean) {
  const navigation = useNavigation();

  useEffect(() => {
    if (!enabled) {
      return;
    }
    const state = navigation.getState();
    if (!state || state.routes.length <= 1) {
      return;
    }
    const current = state.routes[state.index];
    if (!current) {
      return;
    }
    // The stack's own state is spread in so the navigator keeps its
    // `routeNames`, `history` and `preloadedRoutes`. The route keeps its key,
    // so the screen is not remounted.
    const nextState = {
      ...state,
      index: 0,
      routes: [current],
    } as Parameters<typeof navigation.reset>[0];
    navigation.reset(nextState);
  }, [enabled, navigation]);
}
