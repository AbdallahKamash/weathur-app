package com.example.weathur_app

import org.json.JSONArray
import org.json.JSONObject
import java.time.LocalDate
import java.time.format.TextStyle
import java.time.temporal.ChronoUnit
import java.util.Locale
import kotlin.math.abs
import kotlin.math.floor
import kotlin.math.max

/** What the app last handed over. See `lib/data/widget_sync.dart`. */
class WidgetData(private val json: JSONObject) {
    private val city: JSONObject? = json.optJSONObject("city")
    private val saved: JSONObject? =
        if (json.isNull("saved")) null
        else runCatching { JSONObject(json.getString("saved")) }.getOrNull()

    val cityKey: String? = city?.getString("key")
    val query: String? = city?.getString("query")
    val apiKey: String = json.optString("apiKey")
    val fahrenheit = json.optBoolean("fahrenheit")
    val miles = json.optBoolean("miles")
    val theme: String = json.optString("theme", "system")
    val fetched: Long = saved?.optLong("fetched") ?: 0
    val reply: JSONObject? = saved?.optJSONObject("reply")

    val cityName: String
        get() = city?.optString("name").orEmpty().ifEmpty {
            reply?.optJSONObject("location")?.optString("name").orEmpty()
        }

    fun withReply(text: String, at: Long): WidgetData {
        val saved = JSONObject().put("fetched", at).put("reply", JSONObject(text))
        return WidgetData(JSONObject(json.toString()).put("saved", saved.toString()))
    }

    /** This, with [other]'s forecast if that is newer and for the same city. */
    fun keepingNewer(other: WidgetData?): WidgetData {
        val theirs = other?.reply ?: return this
        if (other.cityKey != cityKey || other.fetched <= fetched) return this
        return withReply(theirs.toString(), other.fetched)
    }

    override fun toString() = json.toString()
}

enum class Falling { NOTHING, RAIN, SNOW }

/** The same codes as `fallingFor` in `lib/widgets/sky.dart`. */
fun fallingFor(code: Int): Falling = when (code) {
    1066, 1114, 1117, 1255, 1258, 1279, 1282, in 1210..1225 -> Falling.SNOW
    1063, 1069, 1072, 1204, 1207, 1237, 1240, 1243, 1246, 1249, 1252, 1261,
    1264, 1273, 1276, in 1150..1201 -> Falling.RAIN
    else -> Falling.NOTHING
}

class HourReading(json: JSONObject) {
    val epoch = json.optLong("time_epoch", json.optLong("last_updated_epoch"))
    val time: String = json.optString("time")
    val temp = json.number("temp_c")
    val feels = json.number("feelslike_c")
    val wind = json.number("wind_kph")
    val cloud = json.number("cloud")?.toInt() ?: 0
    val isDay = json.optInt("is_day", 1) != 0
    val condition: String =
        json.optJSONObject("condition")?.optString("text").orEmpty().trim()
    val code = json.optJSONObject("condition")?.optInt("code", 1000) ?: 1000
}

/** One ray. [ray] is 0 to 1, or null when the temperature is missing. */
class DialHour(val reading: HourReading, val clockHour: Int, val ray: Double?)

class DayRange(
    val name: String,
    val low: String,
    val high: String,
    val from: Double,
    val to: Double,
)

/** What a widget shows at [now], by the same rules as the app. */
class WidgetForecast(reply: JSONObject?, fetched: Long, now: Long, fahrenheit: Boolean) {
    val hours: List<DialHour>
    val days: List<DayRange>
    val note: String
    private val fahrenheit = fahrenheit

    val current get() = hours.firstOrNull()?.reading

    init {
        val list = reply?.optJSONObject("forecast")?.optJSONArray("forecastday")
            .objects().filter { runCatching { LocalDate.parse(it.optString("date")) }.isSuccess }
        val all = list.flatMap { it.optJSONArray("hour").objects() }
            .filter { it.number("time_epoch") != null && TIME.matches(it.optString("time")) }
            .map(::HourReading)
        val second = now / 1000
        val start =
            if (all.isEmpty() || second >= all.last().epoch + 3600) -1
            else all.indexOfLast { it.epoch <= second }
        if (start < 0) {
            hours = emptyList()
            days = emptyList()
            note = ""
        } else {
            val live = reply?.optJSONObject("current")?.let(::HourReading)
                ?.takeIf { second - it.epoch < 3600 }
            val next = all.drop(start).take(24)
            val readings = next.mapIndexed { i, h -> if (i == 0) live ?: h else h }
            val known = readings.mapNotNull { it.temp }
            val low = known.minOrNull() ?: 0.0
            val spread = max((known.maxOrNull() ?: 0.0) - low, 4.0)
            hours = next.mapIndexed { i, h ->
                DialHour(
                    readings[i],
                    h.time.substring(11, 13).toInt(),
                    readings[i].temp?.let { (it - low) / spread },
                )
            }
            days = ranges(list, LocalDate.parse(all[start].time.substring(0, 10)))
            note = noteFor(now - fetched)
        }
    }

    fun temp(c: Double?): String {
        if (c == null) return "-"
        val v = if (fahrenheit) c * 9 / 5 + 32 else c
        // Halves away from zero, as in Dart.
        val whole = floor(abs(v) + 0.5).toInt()
        return "${if (v < 0) -whole else whole}°"
    }

    private fun ranges(list: List<JSONObject>, today: LocalDate): List<DayRange> {
        val shown = list.map { LocalDate.parse(it.getString("date")) to it.optJSONObject("day") }
            .filter { it.first >= today }
        val low = shown.mapNotNull { it.second?.number("mintemp_c") }.minOrNull() ?: 0.0
        val high = shown.mapNotNull { it.second?.number("maxtemp_c") }.maxOrNull()
        val spread = if (high == null) 1.0 else max(high - low, 1.0)
        return shown.map { (date, day) ->
            val min = day?.number("mintemp_c")
            val max = day?.number("maxtemp_c")
            DayRange(
                when (ChronoUnit.DAYS.between(today, date)) {
                    0L -> "Today"
                    1L -> "Tomorrow"
                    else -> date.dayOfWeek.getDisplayName(TextStyle.SHORT, Locale.ENGLISH)
                },
                temp(min),
                temp(max),
                ((min ?: low) - low) / spread,
                ((max ?: low) - low) / spread,
            )
        }
    }

    private fun noteFor(age: Long): String {
        if (age >= 3 * HOUR) return "Updated ${ago(age)}"
        val now = fallingFor(hours.first().reading.code)
        fun word(f: Falling) = if (f == Falling.RAIN) "Rain" else "Snow"
        for (h in hours.take(12).drop(1)) {
            val then = fallingFor(h.reading.code)
            if (then == now) continue
            return if (now == Falling.NOTHING) "${word(then)} at ${hourLabel(h.clockHour)}"
            else "${word(now)} until ${hourLabel(h.clockHour)}"
        }
        return hours.first().reading.feels?.let { "Feels like ${temp(it)}" }.orEmpty()
    }

    companion object {
        const val HOUR = 3_600_000L
        private val TIME = Regex("""\d{4}-\d\d-\d\d \d\d:\d\d""")

        fun hourLabel(h: Int) =
            "${if (h % 12 == 0) 12 else h % 12} ${if (h < 12) "AM" else "PM"}"

        private fun ago(age: Long): String {
            val h = age / HOUR
            return if (h < 24) "$h h ago" else if (h < 48) "yesterday" else "${h / 24} days ago"
        }
    }
}

private fun JSONObject.number(key: String): Double? = (opt(key) as? Number)?.toDouble()

private fun JSONArray?.objects(): List<JSONObject> =
    if (this == null) emptyList() else (0 until length()).mapNotNull(::optJSONObject)
