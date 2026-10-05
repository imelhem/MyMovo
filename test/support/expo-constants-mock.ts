/**
 * `expo-constants` test shim.
 *
 * `src/backup/index.ts` reads the app version for the backup envelope so the
 * import screen can say which build produced a file. `expo-constants@57` needs a
 * native module, so tests get the value straight from `app.json` instead of
 * hardcoding it -- if the app version is bumped, these tests follow it.
 */
import appConfig from '../../app.json';

export default {
  expoConfig: {
    version: appConfig.expo.version,
  },
  appOwnership: 'standalone',
} as const;
