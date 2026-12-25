package mymovo.mypp.widget

import android.app.Activity
import android.app.AlertDialog
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.os.Bundle
import android.widget.TextView
import mymovo.mypp.R
import java.util.concurrent.Executors

/** Each widget instance must explicitly choose its own vehicle, even with one car. */
class VehicleWidgetConfigureActivity : Activity() {
    private var widgetId = AppWidgetManager.INVALID_APPWIDGET_ID
    private val worker = Executors.newSingleThreadExecutor()
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setResult(RESULT_CANCELED)
        widgetId = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
        val info = AppWidgetManager.getInstance(this).getAppWidgetInfo(widgetId)
        if (info?.provider !in listOf(ComponentName(this, VehicleWidgetProvider::class.java), ComponentName(this, QuickLogWidgetProvider::class.java))) { finish(); return }
        setContentView(TextView(this).apply { text = getString(R.string.vehicle_widget_loading); setPadding(24, 64, 24, 24) })
        loadVehicles()
    }
    private fun loadVehicles() {
        worker.execute {
            val result = runCatching { WidgetRepository(applicationContext).use { it.vehicles() } }
            runOnUiThread {
                if (isFinishing || isDestroyed) return@runOnUiThread
                result.fold(onSuccess = { cars ->
                    if (cars.isEmpty()) {
                        AlertDialog.Builder(this).setTitle(R.string.vehicle_widget_choose)
                            .setMessage(R.string.vehicle_widget_no_cars)
                            .setPositiveButton(R.string.vehicle_widget_open) { _, _ -> openApp() }
                            .setNegativeButton(android.R.string.cancel) { _, _ -> finish() }.setOnCancelListener { finish() }.show()
                    } else {
                        val prefs = getSharedPreferences(VehicleWidgetProvider.PREFS, MODE_PRIVATE)
                        val selected = prefs.getInt(VehicleWidgetProvider.key(widgetId), -1)
                        val labels = cars.map { it.name + (it.plate?.takeIf { p -> p.isNotBlank() }?.let { p -> " · $p" } ?: "") }.toTypedArray()
                        AlertDialog.Builder(this).setTitle(R.string.vehicle_widget_choose)
                            .setSingleChoiceItems(labels, cars.indexOfFirst { it.id == selected }) { dialog, index ->
                                prefs.edit().putInt(VehicleWidgetProvider.key(widgetId), cars[index].id).apply()
                                VehicleWidgetProvider.updateAllWidgets(applicationContext)
                                setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
                                dialog.dismiss(); finish()
                            }.setNegativeButton(android.R.string.cancel) { _, _ -> finish() }.setOnCancelListener { finish() }.show()
                    }
                }, onFailure = {
                    AlertDialog.Builder(this).setTitle(R.string.vehicle_widget_choose).setMessage(R.string.vehicle_widget_unavailable)
                        .setPositiveButton(R.string.vehicle_widget_retry) { _, _ -> loadVehicles() }
                        .setNeutralButton(R.string.vehicle_widget_open) { _, _ -> openApp() }
                        .setNegativeButton(android.R.string.cancel) { _, _ -> finish() }.setOnCancelListener { finish() }.show()
                })
            }
        }
    }
    private fun openApp() {
        startActivity(Intent(this, mymovo.mypp.MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        finish()
    }
    override fun onDestroy() { worker.shutdown(); super.onDestroy() }
}
