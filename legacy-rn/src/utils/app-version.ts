import Constants from 'expo-constants';

/**
 * The running app's version, read from the real app config.
 *
 * Every screen that shows a version must use this instead of a hard-coded
 * string: a literal in the JSX silently drifts away from the version that was
 * actually built and published, and the only place a version is authoritative
 * is the app config the build was made from.
 */
export function appVersion(): string {
  return Constants.expoConfig?.version ?? '0.0.0';
}

/**
 * The version as displayed in footers, e.g. `v1.0.4`.
 */
export function appVersionLabel(): string {
  return `v${appVersion()}`;
}
