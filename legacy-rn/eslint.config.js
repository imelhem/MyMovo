// https://docs.expo.dev/guides/using-eslint/
const { defineConfig } = require('eslint/config');
const expoConfig = require('eslint-config-expo/flat');
const js = require('@eslint/js');

module.exports = defineConfig([
  expoConfig,
  js.configs.recommended,
  {
    ignores: ['dist/*', '.expo/*'],
  },
]);
