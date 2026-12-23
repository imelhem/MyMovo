const {
  AndroidConfig,
  withAppBuildGradle,
  withBaseMod,
  withGradleProperties,
} = require('@expo/config-plugins');

const RELEASE_GRADLE_PROPERTIES = [
  ['android.enableMinifyInReleaseBuilds', 'true'],
  ['android.enableShrinkResourcesInReleaseBuilds', 'true'],
];

const DEPRECATED_SYSTEM_BAR_STYLE_ITEMS = [
  'android:statusBarColor',
  'android:navigationBarColor',
];

const LOCAL_SIGNING_CONFIG_BLOCK = `        release {
            def localSigningConfigFile = rootProject.file('../.credentials/android/signing.json')
            if (localSigningConfigFile.exists()) {
                def signingData = new groovy.json.JsonSlurper().parse(localSigningConfigFile)
                def keystoreFile = new File(localSigningConfigFile.parentFile, signingData.keystore as String)
                if (keystoreFile.exists()) {
                    storeFile keystoreFile
                    storePassword signingData.storePassword as String
                    keyAlias signingData.alias as String
                    keyPassword signingData.keyPassword as String
                }
            }
        }`;

/**
 * Wires gitignored `.credentials/android/signing.json` into Gradle release signing
 * when present locally, keeping release signing null when absent.
 */
function configureReleaseSigning(contents) {
  let updated = contents;
  if (!updated.includes('localSigningConfigFile')) {
    updated = updated.replace(
      /(signingConfigs\s*\{[\s\S]*?debug\s*\{[\s\S]*?\}\s*)(\})/,
      `$1${LOCAL_SIGNING_CONFIG_BLOCK}\n    $2`,
    );
  }
  updated = updated.replace(
    /(buildTypes\s*\{[\s\S]*?\brelease\s*\{[\s\S]*?signingConfig\s+)[^\r\n]+/,
    "$1(signingConfigs.findByName('release')?.storeFile ? signingConfigs.release : null)",
  );
  return updated;
}

/**
 * Updates an existing Gradle property in place or appends it when absent.
 */
function upsertGradleProperty(properties, key, value) {
  const existing = properties.find(
    (item) => item.type === 'property' && item.key === key,
  );
  if (existing) {
    existing.value = value;
    return;
  }
  properties.push({ type: 'property', key, value });
}

/**
 * Configures Android release R8 optimization/obfuscation and removes deprecated
 * static system bar color XML attributes from AppTheme after SystemBars runs.
 */
module.exports = function withAndroidPlayCompliance(config) {
  config = withGradleProperties(config, (mod) => {
    for (const [key, value] of RELEASE_GRADLE_PROPERTIES) {
      upsertGradleProperty(mod.modResults, key, value);
    }
    return mod;
  });

  config = withAppBuildGradle(config, (mod) => {
    mod.modResults.contents = configureReleaseSigning(
      mod.modResults.contents.replace(
        /getDefaultProguardFile\((["'])proguard-android\.txt\1\)/g,
        'getDefaultProguardFile($1proguard-android-optimize.txt$1)',
      ),
    );
    return mod;
  });

  return withBaseMod(config, {
    platform: 'android',
    mod: 'styles',
    // Run after SystemBars.withSystemBars (via nextMod) so deprecated API 35+ attributes stay stripped.
    action: async ({ modRequest: { nextMod, ...modRequest }, ...rest }) => {
      const results = await nextMod({ modRequest, ...rest });
      const parent = AndroidConfig.Styles.getAppThemeGroup();
      for (const name of DEPRECATED_SYSTEM_BAR_STYLE_ITEMS) {
        results.modResults = AndroidConfig.Styles.assignStylesValue(
          results.modResults,
          {
            add: false,
            parent,
            name,
          },
        );
      }
      return results;
    },
  });
};
