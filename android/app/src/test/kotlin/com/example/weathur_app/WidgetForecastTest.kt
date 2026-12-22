package com.example.weathur_app

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

class WidgetForecastTest {
    private val file = JSONObject(File("../../test/fixtures/widget_cases.json").readText())

    /** The file is written from the app's own logic, so this keeps them alike. */
    @Test
    fun matchesTheApp() {
        val cases = file.getJSONArray("cases")
        assertTrue(cases.length() > 0)
        for (n in 0 until cases.length()) {
            val c = cases.getJSONObject(n)
            val name = c.getString("name")
            val f = WidgetForecast(
                file.getJSONObject("replies").getJSONObject(c.getString("reply")),
                c.getLong("fetched"), c.getLong("now"), c.getBoolean("fahrenheit"),
            )
            val hours = c.getJSONArray("hours")
            assertEquals(name, hours.length(), f.hours.size)
            f.hours.forEachIndexed { i, h ->
                val e = hours.getJSONObject(i)
                assertEquals("$name $i", e.getString("hour"), WidgetForecast.hourLabel(h.clockHour))
                assertEquals("$name $i", e.getString("temp"), f.temp(h.reading.temp))
                assertEquals("$name $i", e.getBoolean("day"), h.reading.isDay)
                assertEquals("$name $i", e.optDouble("ray", -1.0), h.ray ?: -1.0, 0.001)
            }
            assertEquals(name, c.getString("condition"), f.current?.condition.orEmpty())
            assertEquals(name, c.getString("note"), f.note)
            val days = c.getJSONArray("days")
            assertEquals(name, days.length(), f.days.size)
            f.days.forEachIndexed { i, d ->
                val e = days.getJSONObject(i)
                assertEquals(name, e.getString("name"), d.name)
                assertEquals(name, e.getString("low"), d.low)
                assertEquals(name, e.getString("high"), d.high)
                assertEquals(name, e.getDouble("from"), d.from, 0.001)
                assertEquals(name, e.getDouble("to"), d.to, 0.001)
            }
        }
    }

    private fun data(city: String, fetched: Long, temp: Int) = WidgetData(
        JSONObject()
            .put("city", JSONObject().put("key", city).put("query", city).put("name", city))
            .put("saved", """{"fetched":$fetched,"reply":{"t":$temp}}"""),
    )

    @Test
    fun anOlderCopyNeverReplacesANewerForecast() {
        assertEquals(2, data("a", 10, 1).keepingNewer(data("a", 20, 2)).reply!!.getInt("t"))
        assertEquals(1, data("a", 30, 1).keepingNewer(data("a", 20, 2)).reply!!.getInt("t"))
        assertEquals("another city", 1,
            data("b", 10, 1).keepingNewer(data("a", 20, 2)).reply!!.getInt("t"))
    }

    @Test
    fun withoutACityThereIsNothingToShow() {
        val d = WidgetData(JSONObject("""{"city":null,"saved":null}"""))
        assertEquals(null, d.cityKey)
        assertEquals(0, WidgetForecast(d.reply, d.fetched, 0, false).hours.size)
    }
}
