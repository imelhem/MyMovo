/** Load only in a native build, after reaching an eligible screen. */
export function getAdsSdk(): typeof import('react-native-google-mobile-ads') {
  // eslint-disable-next-line @typescript-eslint/no-require-imports
  return require('react-native-google-mobile-ads');
}
