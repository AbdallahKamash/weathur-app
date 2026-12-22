package com.example.weathur_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.util.AtomicFile
import android.util.SizeF
import android.widget.RemoteViews
import org.json.JSONObject
import java.io.File

/** Each size has its own entry in the widget picker; all of them resize. */
class SmallWidget : WeathurWidget()
class MediumWidget : WeathurWidget()
class LargeWidget : WeathurWidget()

abstract class WeathurWidget : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == NEXT_HOUR) Widgets.updateAll(context)
        else super.onReceive(context, intent)
    }

    // Android calls this every half hour, and after a restart.
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        Widgets.updateAll(context)

    override fun onAppWidgetOptionsChanged(
        context: Context, manager: AppWidgetManager, id: Int, options: Bundle,
    ) = Widgets.update(context, manager, id)

    companion object {
        const val NEXT_HOUR = "com.example.weathur_app.NEXT_HOUR"
    }
}

object Widgets {
    private val kinds =
        listOf(SmallWidget::class.java, MediumWidget::class.java, LargeWidget::class.java)

    // Left out of backups, as it holds the weather key.
    private fun file(context: Context) = AtomicFile(File(context.noBackupFilesDir, "widgets.json"))

    @Synchronized
    fun load(context: Context): WidgetData? = runCatching {
        WidgetData(JSONObject(file(context).readFully().decodeToString()))
    }.getOrNull()

    @Synchronized
    fun save(context: Context, data: WidgetData) {
        // Read first: reading during a write throws the write away.
        val text = data.keepingNewer(load(context)).toString()
        val file = file(context)
        val out = file.startWrite()
        try {
            out.write(text.toByteArray())
            file.finishWrite(out)
        } catch (e: Exception) {
            file.failWrite(out)
            throw e
        }
    }

    fun updateAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context) ?: return
        val ids = kinds.flatMap { manager.getAppWidgetIds(ComponentName(context, it)).toList() }
        if (ids.isEmpty()) return
        ids.forEach { update(context, manager, it) }
        wakeNextHour(context)
        WidgetRefreshJob.scheduleIfOld(context)
    }

    fun update(context: Context, manager: AppWidgetManager, id: Int) {
        val data = load(context) ?: WidgetData(JSONObject())
        val painter = WidgetPainter(context, data, System.currentTimeMillis())
        val options = manager.getAppWidgetOptions(id)
        val sizes =
            if (Build.VERSION.SDK_INT >= 31) {
                @Suppress("DEPRECATION")
                options.getParcelableArrayList<SizeF>(AppWidgetManager.OPTION_APPWIDGET_SIZES)
                    ?.distinct()?.take(4)
            } else null
        val views = if (!sizes.isNullOrEmpty() && Build.VERSION.SDK_INT >= 31) {
            RemoteViews(sizes.associateWith {
                views(context, painter, it.width, it.height, sizes.size)
            })
        } else {
            val w = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 170)
            val h = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 170)
            views(context, painter, w.coerceAtLeast(60).toFloat(), h.coerceAtLeast(60).toFloat())
        }
        manager.updateAppWidget(id, views)
    }

    private fun views(
        context: Context, painter: WidgetPainter, w: Float, h: Float, of: Int = 1,
    ) =
        RemoteViews(context.packageName, R.layout.weathur_widget).apply {
            val screen = context.resources.displayMetrics
            val density = screen.density
            // Android refuses an update with over 1.5 screens of pixels in all.
            val pixels = 1.2f * screen.widthPixels * screen.heightPixels / of
            setImageViewBitmap(R.id.picture,
                painter.bitmap(w, h, density, rounded = Build.VERSION.SDK_INT < 31, pixels))
            setContentDescription(R.id.picture, painter.spoken)
            setOnClickPendingIntent(android.R.id.background, PendingIntent.getActivity(
                context, 0,
                Intent(context, MainActivity::class.java)
                    .setAction(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            ))
        }

    /** Turns the dial on the hour. Doesn't wake a sleeping phone. */
    private fun wakeNextHour(context: Context) {
        val half = WidgetForecast.HOUR / 2 // Some time zones start on the half hour.
        val next = (System.currentTimeMillis() / half + 1) * half + 2000
        val intent = Intent(context, SmallWidget::class.java).setAction(WeathurWidget.NEXT_HOUR)
        context.getSystemService(AlarmManager::class.java)?.set(
            AlarmManager.RTC, next,
            PendingIntent.getBroadcast(context, 0, intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT),
        )
    }
}
