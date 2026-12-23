package mymovo.mypp.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import mymovo.mypp.MainActivity
import mymovo.mypp.R
import java.text.NumberFormat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.Executors

/** Original component retained so installed widget selections survive upgrades. */
open class VehicleWidgetProvider : AppWidgetProvider() {
    companion object {
        const val PREFS = "mymovo_widget_prefs"
        const val REFRESH = "mymovo.mypp.widget.REFRESH"
        private val worker = Executors.newSingleThreadExecutor()
        fun key(widgetId: Int) = "vehicle_for_widget_$widgetId"
        fun updateAllWidgets(context: Context) {
            val app = context.applicationContext
            worker.execute {
                val manager = AppWidgetManager.getInstance(app)
                listOf(VehicleWidgetProvider::class.java, QuickLogWidgetProvider::class.java).forEach { provider ->
                    manager.getAppWidgetIds(ComponentName(app, provider)).forEach { render(app, manager, it) }
                }
            }
        }
        private fun configure(context: Context, id: Int): PendingIntent = PendingIntent.getActivity(context, id,
            Intent(context, VehicleWidgetConfigureActivity::class.java).putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
                .setData(Uri.parse("mymovo-widget://configure/$id")), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        private fun open(context: Context, id: Int, vehicle: Int, action: String): PendingIntent = PendingIntent.getActivity(context, id,
            Intent(context, MainActivity::class.java).setAction(Intent.ACTION_VIEW)
                .setData(Uri.parse("mymovo:///widget?vehicleId=$vehicle&action=$action&widgetId=$id"))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        private fun render(context: Context, manager: AppWidgetManager, id: Int) {
            val info = manager.getAppWidgetInfo(id) ?: return
            val quick = info.provider == ComponentName(context, QuickLogWidgetProvider::class.java)
            val views = RemoteViews(context.packageName, if (quick) R.layout.widget_quick_log else R.layout.widget_layout)
            val selected = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getInt(key(id), -1)
            views.setOnClickPendingIntent(R.id.vehicle_widget_choose, configure(context, id))
            views.setOnClickPendingIntent(R.id.vehicle_widget_root, configure(context, id))
            val refresh = Intent(context, if (quick) QuickLogWidgetProvider::class.java else VehicleWidgetProvider::class.java)
                .setAction(REFRESH).setData(Uri.parse("mymovo-widget://refresh/$id")).putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
            views.setOnClickPendingIntent(R.id.vehicle_widget_refresh, PendingIntent.getBroadcast(context, id, refresh, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
            val rows = intArrayOf(R.id.widget_row_0, R.id.widget_row_1, R.id.widget_row_2)
            if (quick) views.setViewVisibility(R.id.vehicle_widget_actions, View.GONE)
            else rows.forEach { views.setViewVisibility(it, View.GONE) }
            try {
                WidgetRepository(context).use { repository ->
                    val car = repository.vehicles().find { it.id == selected }
                    if (car == null) {
                        views.setTextViewText(R.id.vehicle_widget_status, context.getString(if (selected > 0) R.string.vehicle_widget_missing else R.string.vehicle_widget_choose))
                    } else {
                        views.setTextViewText(R.id.vehicle_widget_name, if (quick) car.name else context.getString(R.string.widget_reminders))
                        views.setTextViewText(R.id.vehicle_widget_status, car.name)
                        views.setOnClickPendingIntent(R.id.vehicle_widget_root, open(context, id, car.id, if (quick) "open" else "reminders"))
                        if (quick) {
                            val buttons = mapOf(R.id.widget_action_fuel to "fuel", R.id.widget_action_expense to "expense", R.id.widget_action_service to "service", R.id.widget_action_route to "route", R.id.widget_action_income to "income", R.id.widget_action_checklist to "checklist", R.id.widget_action_reminder to "reminder")
                            buttons.forEach { (button, action) -> views.setOnClickPendingIntent(button, open(context, id, car.id, action)) }
                            views.setViewVisibility(R.id.vehicle_widget_actions, View.VISIBLE)
                            views.setViewVisibility(R.id.vehicle_widget_status, View.GONE)
                        } else {
                            val reminders = repository.reminders(car)
                            val today = SimpleDateFormat("yyyy-MM-dd", Locale.ROOT).format(Date())
                            val dates = SimpleDateFormat("yyyy-MM-dd", Locale.ROOT).apply { timeZone = TimeZone.getTimeZone("UTC"); isLenient = false }
                            if (reminders.isEmpty()) views.setTextViewText(R.id.vehicle_widget_status, car.name + " · " + context.getString(R.string.vehicle_widget_none))
                            val titles = intArrayOf(R.id.widget_title_0, R.id.widget_title_1, R.id.widget_title_2)
                            val dues = intArrayOf(R.id.widget_due_0, R.id.widget_due_1, R.id.widget_due_2)
                            reminders.forEachIndexed { index, reminder ->
                                views.setViewVisibility(rows[index], View.VISIBLE)
                                views.setTextViewText(titles[index], reminder.title)
                                val details = mutableListOf<String>()
                                reminder.distance?.let { due ->
                                    val delta = due - car.odometer
                                    val unit = if (car.unit == "hours") context.getString(R.string.vehicle_widget_hours) else car.unit
                                    val remaining = NumberFormat.getInstance().format(kotlin.math.abs(delta)) + " " + unit
                                    details.add(NumberFormat.getInstance().format(due) + " " + unit + " · " + context.getString(if (delta < 0) R.string.widget_overdue else R.string.widget_remaining, remaining))
                                }
                                reminder.date?.let { date ->
                                    val days = runCatching { (dates.parse(date.take(10))!!.time - dates.parse(today)!!.time) / 86400000L }.getOrNull()
                                    details.add(date + (days?.let { " · " + if (it == 0L) context.getString(R.string.widget_today) else context.getString(if (it < 0) R.string.widget_overdue else R.string.widget_remaining, context.getString(R.string.widget_days, kotlin.math.abs(it))) } ?: ""))
                                }
                                views.setTextViewText(dues[index], details.joinToString("\n"))
                                views.setTextColor(dues[index], if ((reminder.distance?.let { it < car.odometer } == true) || (reminder.date?.let { it.take(10) < today } == true)) 0xFFE76C67.toInt() else context.getColor(R.color.widget_muted))
                            }
                        }
                    }
                }
            } catch (_: Exception) {
                views.setTextViewText(R.id.vehicle_widget_status, context.getString(R.string.vehicle_widget_retry_hint))
            }
            runCatching { manager.updateAppWidget(id, views) }
        }
    }
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val pending = goAsync()
        worker.execute { try { ids.forEach { render(context.applicationContext, manager, it) } } finally { pending.finish() } }
    }
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == REFRESH) {
            val id = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, -1)
            if (id <= 0) return
            val pending = goAsync()
            worker.execute { try { render(context.applicationContext, AppWidgetManager.getInstance(context), id) } finally { pending.finish() } }
        } else if (intent.action == Intent.ACTION_CONFIGURATION_CHANGED || intent.action == Intent.ACTION_TIME_CHANGED || intent.action == Intent.ACTION_DATE_CHANGED) {
            onUpdate(context, AppWidgetManager.getInstance(context), AppWidgetManager.getInstance(context).getAppWidgetIds(ComponentName(context, javaClass)))
        } else super.onReceive(context, intent)
    }
    override fun onDeleted(context: Context, ids: IntArray) {
        val edit = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
        ids.forEach { edit.remove(key(it)) }; edit.apply()
    }
}
class QuickLogWidgetProvider : VehicleWidgetProvider()
