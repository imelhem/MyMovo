const fs = require('fs');
const path = require('path');
const {
  withAndroidManifest,
  withDangerousMod,
  withMainActivity,
  AndroidConfig,
} = require('@expo/config-plugins');

module.exports = function withVehicleWidget(config) {
  config = withAndroidManifest(config, (mod) => {
    const app = AndroidConfig.Manifest.getMainApplicationOrThrow(
      mod.modResults,
    );
    app.receiver ??= [];
    app.receiver = app.receiver.filter(
      (item) =>
        !/(VehicleWidgetProvider|QuickLogWidgetProvider)$/.test(
          item.$['android:name'],
        ),
    );
    for (const quick of [false, true])
      app.receiver.push({
        $: {
          'android:name': quick
            ? '.widget.QuickLogWidgetProvider'
            : '.widget.VehicleWidgetProvider',
          'android:exported': 'false',
          'android:label': quick
            ? '@string/widget_quick'
            : '@string/widget_reminders',
        },
        'intent-filter': [
          {
            action: [
              ...[
                'android.intent.action.CONFIGURATION_CHANGED',
                'android.intent.action.TIME_SET',
                'android.intent.action.DATE_CHANGED',
              ].map((name) => ({ $: { 'android:name': name } })),
              {
                $: {
                  'android:name': 'android.appwidget.action.APPWIDGET_UPDATE',
                },
              },
            ],
          },
        ],
        'meta-data': [
          {
            $: {
              'android:name': 'android.appwidget.provider',
              'android:resource': quick
                ? '@xml/widget_quick_info'
                : '@xml/widget_info',
            },
          },
        ],
      });
    app.activity ??= [];
    app.activity = app.activity.filter(
      (item) =>
        !item.$['android:name'].endsWith('VehicleWidgetConfigureActivity'),
    );
    app.activity.push({
      $: {
        'android:name': '.widget.VehicleWidgetConfigureActivity',
        'android:exported': 'true',
        'android:theme': '@android:style/Theme.DeviceDefault.NoActionBar',
        'android:label': '@string/vehicle_widget_choose',
      },
      'intent-filter': [
        {
          action: [
            {
              $: {
                'android:name': 'android.appwidget.action.APPWIDGET_CONFIGURE',
              },
            },
          ],
        },
      ],
    });
    return mod;
  });
  config = withMainActivity(config, (mod) => {
    if (!mod.modResults.contents.includes('// mymovo-widget-refresh')) {
      mod.modResults.contents = mod.modResults.contents.replace(
        /\n}\s*$/,
        `
  // mymovo-widget-refresh: query saved data after the app leaves the foreground.
  override fun onStop() {
    super.onStop()
    mymovo.mypp.widget.VehicleWidgetProvider.updateAllWidgets(applicationContext)
  }
}
`,
      );
    }
    return mod;
  });
  return withDangerousMod(config, [
    'android',
    async (mod) => {
      copyWidgetSources(mod.modRequest.projectRoot);
      return mod;
    },
  ]);
};
function copyWidgetSources(root) {
  const source = path.join(root, 'native/vehicle-widget');
  const main = path.join(root, 'android/app/src/main');
  fs.mkdirSync(path.join(main, 'java/mymovo/mypp/widget'), { recursive: true });
  fs.cpSync(
    path.join(source, 'java'),
    path.join(main, 'java/mymovo/mypp/widget'),
    { recursive: true },
  );
  fs.cpSync(path.join(source, 'res'), path.join(main, 'res'), {
    recursive: true,
  });
  fs.mkdirSync(path.join(main, 'assets'), { recursive: true });
  fs.cpSync(path.join(source, 'assets'), path.join(main, 'assets'), {
    recursive: true,
  });
}
module.exports.copyWidgetSources = copyWidgetSources;
