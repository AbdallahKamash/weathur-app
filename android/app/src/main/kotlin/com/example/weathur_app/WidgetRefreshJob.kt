package com.example.weathur_app

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.net.Uri
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import kotlin.concurrent.thread

/** Downloads the forecast for the widgets once there is a connection. */
class WidgetRefreshJob : JobService() {
    @Volatile private var stopped = false

    override fun onStartJob(params: JobParameters): Boolean {
        thread {
            val again = try {
                refresh()
                false
            } catch (_: IOException) {
                true
            } catch (_: Exception) {
                false // An unusable reply. The next update tries again.
            }
            if (!stopped) jobFinished(params, again)
        }
        return true
    }

    override fun onStopJob(params: JobParameters): Boolean {
        stopped = true
        return true
    }

    private fun refresh() {
        val data = Widgets.load(this) ?: return
        val query = data.query ?: return
        val address = Uri.parse("https://api.weatherapi.com/v1/forecast.json").buildUpon()
            .appendQueryParameter("key", data.apiKey)
            .appendQueryParameter("q", query)
            .appendQueryParameter("days", "5")
            .appendQueryParameter("aqi", "no")
            .appendQueryParameter("alerts", "no")
            .build().toString()
        val link = URL(address).openConnection() as HttpURLConnection
        val reply = try {
            link.connectTimeout = 15_000
            link.readTimeout = 15_000
            if (link.responseCode != 200) return
            link.inputStream.use { it.readBytes().decodeToString() }
        } finally {
            link.disconnect()
        }
        val now = System.currentTimeMillis()
        val fresh = data.withReply(reply, now)
        // A broken reply must not replace a good forecast.
        if (WidgetForecast(fresh.reply, now, now, false).hours.isEmpty()) return
        // The city may have changed during the download.
        if (Widgets.load(this)?.cityKey != data.cityKey) return
        Widgets.save(this, (Widgets.load(this) ?: return).withReply(reply, now))
        Widgets.updateAll(this)
    }

    companion object {
        private const val ID = 4101

        fun scheduleIfOld(context: Context) {
            val data = Widgets.load(context) ?: return
            if (data.query == null || data.apiKey.isEmpty()) return
            if (System.currentTimeMillis() - data.fetched < WidgetForecast.HOUR) return
            val jobs = context.getSystemService(JobScheduler::class.java) ?: return
            if (jobs.getPendingJob(ID) != null) return
            jobs.schedule(
                JobInfo.Builder(ID, ComponentName(context, WidgetRefreshJob::class.java))
                    .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                    .build())
        }
    }
}
