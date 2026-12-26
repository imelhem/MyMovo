package mymovo.mypp

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// A FragmentActivity, which local_auth's biometric prompt needs (App Lock
// PIN reset). The class name and package are frozen: deep links and the
// widget address `mymovo.mypp/.MainActivity`; the launcher reaches it
// through the `.Icon<Theme>` activity-aliases in AndroidManifest.xml.
class MainActivity : FlutterFragmentActivity() {
  // Legacy mymovo-widget-refresh: query saved data after the app leaves the
  // foreground.
  override fun onStop() {
    super.onStop()
    mymovo.mypp.widget.VehicleWidgetProvider.updateAllWidgets(applicationContext)
    // Android ends the task of a launcher entry that is disabled, so the
    // icon switches once the user has left the app, not under their finger.
    pendingIcon?.let(::setLauncherIcon)
    pendingIcon = null
  }

  private var pendingIcon: String? = null

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mymovo/app_icon")
      .setMethodCallHandler { call, result ->
        if (call.method != "set") {
          result.notImplemented()
          return@setMethodCallHandler
        }
        val alias = call.arguments as? String
        if (alias == null || alias !in ICON_ALIASES) {
          result.success(false)
        } else {
          pendingIcon = alias
          result.success(true)
        }
      }
  }

  /// Enables the launcher alias [alias] (".IconPlum") and disables the
  /// others; the new one first, so there is never no launcher entry.
  private fun setLauncherIcon(alias: String) {
    val pm = packageManager
    fun set(name: String, on: Boolean) = pm.setComponentEnabledSetting(
      ComponentName(packageName, "$packageName$name"),
      if (on) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
      else PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
      PackageManager.DONT_KILL_APP,
    )
    set(alias, true)
    for (other in ICON_ALIASES) if (other != alias) set(other, false)
  }

  companion object {
    private val ICON_ALIASES = listOf(
      ".IconTeal", ".IconClassic", ".IconRoadBlue",
      ".IconAsphalt", ".IconRacing", ".IconPlum",
    )
  }
}
