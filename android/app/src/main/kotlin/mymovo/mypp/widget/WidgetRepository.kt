package mymovo.mypp.widget

import android.content.Context
import android.database.sqlite.SQLiteDatabase
import java.io.File

data class WidgetVehicle(val id: Int, val name: String, val plate: String?, val photo: String?, val odometer: Long, val unit: String)
data class WidgetReminder(val title: String, val date: String?, val distance: Long?)

/** Read-only access to Expo SQLite's existing file. Never creates or migrates it. */
class WidgetRepository(private val context: Context) : AutoCloseable {
    private val database: SQLiteDatabase
    init {
        val file = File(context.filesDir, "SQLite/vehico.db")
        check(file.exists()) { "Open myMovo to initialize its database" }
        database = SQLiteDatabase.openDatabase(file.absolutePath, null, SQLiteDatabase.OPEN_READONLY)
    }
    fun vehicles(): List<WidgetVehicle> {
        val sql = context.assets.open("vehicle_widget_vehicles.sql").bufferedReader().use { it.readText() }
        return database.rawQuery(sql, null).use { cursor ->
            buildList {
                while (cursor.moveToNext()) add(WidgetVehicle(cursor.getInt(0), cursor.getString(1), cursor.getString(2), cursor.getString(3), cursor.getLong(4), cursor.getString(5)))
            }
        }
    }
    fun reminders(vehicle: WidgetVehicle): List<WidgetReminder> {
        val sql = context.assets.open("widget_reminders.sql").bufferedReader().use { it.readText() }
        return database.rawQuery(sql, arrayOf(vehicle.odometer.toString(), vehicle.id.toString(), vehicle.odometer.toString(), vehicle.id.toString())).use { cursor ->
            buildList { while (cursor.moveToNext()) add(WidgetReminder(cursor.getString(0), cursor.getString(1), if (cursor.isNull(2)) null else cursor.getLong(2))) }
        }
    }
    override fun close() = database.close()
}
