package mymovo.mypp

import io.flutter.embedding.android.FlutterFragmentActivity

// A FragmentActivity, which local_auth's biometric prompt needs (App Lock
// PIN reset). The class name and package are frozen: the launcher, deep
// links and the widget address `mymovo.mypp/.MainActivity`.
class MainActivity : FlutterFragmentActivity() {
  // Legacy mymovo-widget-refresh: query saved data after the app leaves the
  // foreground.
  override fun onStop() {
    super.onStop()
    mymovo.mypp.widget.VehicleWidgetProvider.updateAllWidgets(applicationContext)
  }
}
