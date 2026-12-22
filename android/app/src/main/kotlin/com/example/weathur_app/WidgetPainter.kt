package com.example.weathur_app

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Typeface
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.sqrt

/** Draws a widget with the app's own shapes. Lengths are in dp. */
class WidgetPainter(context: Context, private val data: WidgetData, now: Long) {
    private val forecast = WidgetForecast(data.reply, data.fetched, now, data.fahrenheit)
    private val current = forecast.current
    private val dark = when (data.theme) {
        "dark" -> true
        "light" -> false
        else -> current?.isDay == false
    }
    private val paper = if (dark) BLACK else WHITE
    private val ink = if (dark) WHITE else BLACK
    private val assets = context.assets
    private val bold = font("Bold")
    private val semibold = font("Semibold")
    private val medium = font("Medium")
    private val pen = Paint(Paint.ANTI_ALIAS_FLAG)

    private fun font(weight: String) = runCatching {
        Typeface.createFromAsset(
            assets, "flutter_assets/assets/fonts/ClashDisplay/ClashDisplay-$weight.otf")
    }.getOrDefault(Typeface.DEFAULT_BOLD)

    /** The greys of `Shades` in `lib/theme/app_theme.dart`. */
    private fun shade(t: Float): Int {
        fun mix(a: Int, b: Int) = (a + (b - a) * t).roundToInt()
        return Color.rgb(
            mix(Color.red(paper), Color.red(ink)),
            mix(Color.green(paper), Color.green(ink)),
            mix(Color.blue(paper), Color.blue(ink)),
        )
    }

    val spoken: String
        get() = if (current == null) "Weathur. Open to update."
        else listOf(
            data.cityName,
            if (current.temp == null) "temperature unknown"
            else "${forecast.temp(current.temp).replace("°", "")} degrees",
            current.condition, forecast.note,
        ).filter { it.isNotEmpty() }.joinToString(", ")

    fun bitmap(w: Float, h: Float, density: Float, rounded: Boolean, pixels: Float = MAX_PIXELS): Bitmap {
        val scale = min(density, sqrt(min(pixels, MAX_PIXELS) / (w * h)))
        val image = Bitmap.createBitmap(
            max(1, (w * scale).roundToInt()), max(1, (h * scale).roundToInt()),
            Bitmap.Config.ARGB_8888,
        )
        val canvas = Canvas(image)
        canvas.scale(image.width / w, image.height / h)
        if (rounded) {
            canvas.clipPath(Path().apply {
                addRoundRect(RectF(0f, 0f, w, h), 24f, 24f, Path.Direction.CW)
            })
        }
        canvas.drawColor(paper)
        when {
            current == null -> nothing(canvas, w, h)
            w < 240 -> small(canvas, w, h)
            h < 260 -> medium(canvas, w, h)
            else -> large(canvas, w, h)
        }
        return image
    }

    private fun small(canvas: Canvas, w: Float, h: Float) {
        scene(canvas, w, h)
        val name = h - w > 34
        val r = min(w, if (name) h - 28 else h) / 2 - 5
        dial(canvas, w / 2, (if (name) h - 24 else h) / 2, r)
        if (name) {
            text(canvas, data.cityName, w / 2, h - 16, 15f, semibold, ink, w - 28, Paint.Align.CENTER)
        }
    }

    private fun medium(canvas: Canvas, w: Float, h: Float) {
        scene(canvas, w, h)
        val r = min(h / 2 - 7, w * 0.235f)
        dial(canvas, 12 + r, h / 2, r)
        val left = 12 + 2 * r + 16
        val room = w - left - 18
        val top = max(16f, (h - 190) / 2)
        val under = heading(canvas, left, top, room)
        bars(canvas, left, under + 10, room, h - max(16f, top) - under - 10)
    }

    private fun large(canvas: Canvas, w: Float, h: Float) {
        scene(canvas, w, h)
        val days = forecast.days.take(if (h > 420) 5 else 3)
        val row = min(48f, (h * 0.46f - 8 * (days.size - 1)) / max(days.size, 3))
        val below = if (days.isEmpty()) 0f else days.size * row + (days.size - 1) * 8
        val space = h - below - 16
        val r = min((space - 20) / 2, w * 0.24f)
        val middle = 6 + space / 2
        dial(canvas, 14 + r, middle, r)
        val left = 14 + 2 * r + 18
        val room = w - left - 18
        val facts = listOf(
            "Feels like" to forecast.temp(current?.feels),
            "Wind" to wind(),
        )
        // What it feels like has its own row here.
        val note = forecast.note.takeUnless { it.startsWith("Feels like") }.orEmpty()
        val high = (if (note.isEmpty()) 43f else 62f) + 14 + facts.size * 22
        var y = heading(canvas, left, middle - high / 2, room, note) + 14
        for ((label, value) in facts) {
            y += 15
            text(canvas, label, left, y, 13f, medium, shade(MID), room * 0.6f)
            text(canvas, value, left + room, y, 14f, semibold, ink, room * 0.5f, Paint.Align.RIGHT)
            y += 7
        }
        y = h - below - 16
        for (d in days) {
            day(canvas, d, 16f, y, w - 32, row)
            y += row + 8
        }
    }

    /** City, condition and the useful line. Returns where they end. */
    private fun heading(
        canvas: Canvas, x: Float, y: Float, room: Float, note: String = forecast.note,
    ): Float {
        text(canvas, data.cityName, x, y + 17, 20f, bold, ink, room)
        text(canvas, current!!.condition.ifEmpty { "-" }, x, y + 38, 14f, medium, ink, room)
        if (note.isEmpty()) return y + 43
        text(canvas, note, x, y + 57, 14f, medium, shade(MID), room)
        return y + 62
    }

    /** The next hours, every second one. */
    private fun bars(canvas: Canvas, x: Float, y: Float, w: Float, h: Float) {
        if (h < 52) return
        val count = min(5, (w / 36).toInt())
        val shown = forecast.hours.drop(1).filterIndexed { i, _ -> i % 2 == 1 }.take(count)
        val step = w / count
        val tall = min(h - 34, 48f)
        val base = y + h - 17
        shown.forEachIndexed { i, hour ->
            val cx = x + step * (i + 0.5f)
            val night = !hour.reading.isDay
            hour.ray?.let {
                val high = 10 + (tall - 10) * it.toFloat()
                pen.color = shade(if (night) FAINT else MID)
                canvas.drawRoundRect(cx - 5, base - high, cx + 5, base, 5f, 5f, pen)
                text(canvas, forecast.temp(hour.reading.temp), cx + 1.5f, base - high - 5, 13f,
                    semibold, ink, step, Paint.Align.CENTER)
            } ?: text(canvas, "-", cx, base - 5, 13f, semibold, ink, step, Paint.Align.CENTER)
            text(canvas, WidgetForecast.hourLabel(hour.clockHour), cx, y + h - 2, 11f, medium,
                shade(MID), step - 3, Paint.Align.CENTER)
        }
    }

    private fun day(canvas: Canvas, d: DayRange, x: Float, y: Float, w: Float, h: Float) {
        pen.color = shade(TILE)
        val round = min(h / 2, 20f)
        canvas.drawRoundRect(x, y, x + w, y + h, round, round, pen)
        val base = y + h / 2 + 5
        text(canvas, d.name, x + 16, base, 15f, semibold, ink, w * 0.3f)
        val from = x + w * 0.52f
        val to = x + w - 62
        text(canvas, d.low, from - 10, base, 14f, medium, shade(MID), 40f, Paint.Align.RIGHT)
        text(canvas, d.high, to + 12, base, 14f, semibold, ink, 40f)
        val cy = y + h / 2
        val line = Paint(pen).apply {
            strokeWidth = 8f
            strokeCap = Paint.Cap.ROUND
        }
        val run = to - from - 8
        line.color = shade(TRACK)
        canvas.drawLine(from + 4, cy, from + 4 + run, cy, line)
        line.color = ink
        canvas.drawLine(from + 4 + run * d.from.toFloat(), cy, from + 4 + run * d.to.toFloat(),
            cy, line)
    }

    private fun wind(): String {
        val kph = current?.wind ?: return "-"
        return if (data.miles) "${(kph / 1.609344).roundToInt()} mph" else "${kph.roundToInt()} km/h"
    }

    /** The same measurements as `DialPainter` in `lib/dial/dial_painter.dart`. */
    private fun dial(canvas: Canvas, cx: Float, cy: Float, r: Float) {
        val line = Paint(pen).apply { strokeCap = Paint.Cap.ROUND }
        forecast.hours.forEachIndexed { i, h ->
            val length = h.ray?.toFloat() ?: return@forEachIndexed
            val picked = i == 0
            line.strokeWidth =
                r * if (picked) 0.105f else if (h.clockHour % 3 == 0) 0.078f else 0.044f
            line.color = when {
                picked -> ink
                h.reading.isDay -> shade(MID)
                else -> shade(FAINT)
            }
            val a = h.clockHour * 2 * PI / 24 - PI / 2
            val end = 0.70f + 0.19f * length + if (picked) 0.04f else 0f
            val x = cos(a).toFloat() * r
            val y = sin(a).toFloat() * r
            canvas.drawLine(cx + x * 0.64f, cy + y * 0.64f, cx + x * end, cy + y * end, line)
        }
        pen.color = ink
        canvas.drawCircle(cx, cy, r * 0.5f, pen)
        if (current?.isDay == false) {
            canvas.save()
            canvas.clipPath(Path().apply { addCircle(cx, cy, r * 0.5f, Path.Direction.CW) })
            pen.color = shade(GHOST)
            canvas.drawCircle(cx + cos(BITE).toFloat() * r * 0.665f,
                cy + sin(BITE).toFloat() * r * 0.665f, r * 0.33f, pen)
            canvas.restore()
        }
        val size = r * 0.42f
        text(canvas, forecast.temp(current?.temp), cx + size * 0.08f, cy + size * 0.36f, size, bold,
            paper, r * 0.84f, Paint.Align.CENTER)
    }

    /** Clouds, rain, snow and stars for the current hour, standing still. */
    private fun scene(canvas: Canvas, w: Float, h: Float) {
        val now = current ?: return
        val area = w * h / (170 * 170)
        if (!now.isDay) {
            pen.color = shade(GHOST)
            for (i in 0 until (16 * area * (1 - now.cloud / 100f)).toInt().coerceIn(0, 60)) {
                canvas.drawCircle(w * across(i), h * down(i),
                    if (i % 4 == 0) 1.6f else 0.9f, pen)
            }
        }
        pen.color = shade(CLOUD)
        for ((x, y, share) in CLOUDS.take((now.cloud / 25f).roundToInt())) {
            val scale = min(min(w, h), 220f) * share / 376
            val half = 120 * scale
            val cy = (h * y).coerceIn(half + 2, max(half + 2, h - half - 2))
            for ((lx, ly, lr) in LOBES) {
                canvas.drawCircle(w * x + (lx - 188) * scale, cy + (ly - 120) * scale, lr * scale,
                    pen)
            }
        }
        val falling = fallingFor(now.code)
        if (falling == Falling.NOTHING) return
        val line = Paint(pen).apply {
            strokeWidth = 2f
            strokeCap = Paint.Cap.ROUND
            color = shade(TRACK)
        }
        for (i in 0 until (24 * area).toInt().coerceAtMost(70)) {
            val x = w * across(i)
            val y = h * down(i)
            if (falling == Falling.SNOW) canvas.drawCircle(x, y, 2f, line)
            else canvas.drawLine(x, y, x - 3, y + 10, line)
        }
    }

    /** The outlined sun of the app's loading screen. */
    private fun nothing(canvas: Canvas, w: Float, h: Float) {
        val r = min(min(w, h - 30) / 2 - 10, 72f)
        val cx = w / 2
        val cy = (h - 26) / 2
        val line = Paint(pen).apply {
            style = Paint.Style.STROKE
            strokeCap = Paint.Cap.ROUND
            color = ink
            strokeWidth = r * 0.05f
        }
        canvas.drawCircle(cx, cy, r * 0.5f, line)
        line.strokeWidth = r * 0.13f
        for (i in 0 until 8) {
            val a = (i + 0.5) * PI / 4 - PI / 2
            val x = cos(a).toFloat() * r
            val y = sin(a).toFloat() * r
            canvas.drawLine(cx + x * 0.7f, cy + y * 0.7f, cx + x * 0.92f, cy + y * 0.92f, line)
        }
        text(canvas, "Open Weathur", cx, cy + r + 18, 15f, semibold, ink, w - 24, Paint.Align.CENTER)
    }

    /** One line that shrinks a little, then ends in dots, to stay inside [room]. */
    private fun text(
        canvas: Canvas, value: String, x: Float, y: Float, size: Float, face: Typeface,
        color: Int, room: Float, align: Paint.Align = Paint.Align.LEFT,
    ) {
        val p = Paint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG).apply {
            typeface = face
            textSize = size
            this.color = color
            textAlign = align
            fontFeatureSettings = "tnum"
        }
        val wide = p.measureText(value)
        if (wide > room) p.textSize = size * max(room / wide, 0.8f)
        var shown = value
        while (shown.length > 1 && p.measureText(shown) > room) {
            shown = shown.dropLast(if (shown.endsWith("…")) 2 else 1).trimEnd() + "…"
        }
        canvas.drawText(shown, x, y, p)
    }

    private companion object {
        const val MID = 0.72f
        const val FAINT = 0.52f
        const val GHOST = 0.28f
        const val TRACK = 0.14f
        const val CLOUD = 0.1f
        const val TILE = 0.06f
        const val BITE = -0.65
        const val MAX_PIXELS = 1_600_000f
        val BLACK = Color.rgb(0x1C, 0x1C, 0x20)
        val WHITE = Color.rgb(0xF7, 0xF7, 0xF7)

        /** Centre as a share of the widget, width as a share of its short side. */
        val CLOUDS = listOf(
            Triple(0.90f, 0.20f, 0.62f), Triple(0.06f, 0.86f, 0.52f),
            Triple(0.46f, 0.92f, 0.36f), Triple(0.34f, 0.10f, 0.40f),
        )
        val LOBES = listOf(
            Triple(106f, 88f, 73f), Triple(224f, 87f, 87f), Triple(81f, 157f, 81f),
            Triple(193f, 157f, 83f), Triple(296f, 159f, 80f),
        )

        // Evenly spread, with no visible rows, and the same every time.
        fun across(i: Int) = (0.5 + i * 0.7548777).mod(1.0).toFloat()
        fun down(i: Int) = (0.5 + i * 0.5698403).mod(1.0).toFloat()
    }
}
