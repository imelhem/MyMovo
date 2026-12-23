const { getDefaultConfig } = require('expo/metro-config');
const { withNativeWind } = require('nativewind/metro');
const fs = require('fs');
const path = require('path');

const config = getDefaultConfig(__dirname);

config.resolver.assetExts.push('wasm');

config.resolver.resolveRequest = (context, moduleName, platform) => {
  const originModulePath = context.originModulePath || '';
  const rnsvgMarker = path.sep + 'react-native-svg' + path.sep + 'lib' + path.sep;

  if (
    platform === 'web' &&
    moduleName.startsWith('.') &&
    originModulePath.includes(rnsvgMarker)
  ) {
    const candidate = path.resolve(path.dirname(originModulePath), moduleName);
    for (const ext of ['.js', '.mjs', '.json', '.jsx', '.ts', '.tsx']) {
      if (fs.existsSync(candidate + ext)) {
        return { type: 'sourceFile', filePath: candidate + ext };
      }
    }
  }

  return context.resolveRequest(context, moduleName, platform);
};

module.exports = withNativeWind(config, { input: './src/global.css' });
