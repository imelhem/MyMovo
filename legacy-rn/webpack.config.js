const createExpoWebpackConfigAsync = require('@expo/webpack-config');
const webpack = require('webpack');
const path = require('path');

const APP_ROOT = path.resolve(__dirname, 'src/app');
const SRC_ROOT = path.resolve(__dirname, 'src');

module.exports = async function (env, argv) {
  const config = await createExpoWebpackConfigAsync(env, argv);

  // Replace expo-router's _ctx.web.js with our shim that uses absolute path
  config.plugins = config.plugins || [];
  config.plugins.push(
    new webpack.NormalModuleReplacementPlugin(
      /expo-router\/_ctx\.web\.js$/,
      path.resolve(__dirname, 'webpack-ctx-shim.js')
    )
  );

  // Add @/ alias pointing to src/
  config.resolve = config.resolve || {};
  config.resolve.alias = config.resolve.alias || {};
  config.resolve.alias['@'] = SRC_ROOT;

  // Mock node: scheme imports for browser builds
  config.resolve.alias['node:async_hooks'] = false;

  // Add fallbacks for Node.js built-ins
  config.resolve.fallback = config.resolve.fallback || {};
  const nodeBuiltins = [
    'async_hooks', 'buffer', 'crypto', 'events', 'fs', 'http', 'https',
    'net', 'os', 'path', 'stream', 'url', 'zlib', 'util', 'assert',
    'child_process', 'cluster', 'dgram', 'dns', 'module', 'perf_hooks',
    'process', 'querystring', 'readline', 'repl', 'tls', 'tty', 'v8',
    'vm', 'wasi', 'worker_threads',
  ];
  for (const builtin of nodeBuiltins) {
    config.resolve.fallback[builtin] = false;
  }

  return config;
};
