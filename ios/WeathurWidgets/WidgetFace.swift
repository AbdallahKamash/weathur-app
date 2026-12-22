import SwiftUI

/// Draws a widget with the app's own shapes.
///
/// Drawn twice: the disc and the current hour take the accent colour on tinted
/// home screens, and everything else stays white.
struct WidgetFace: View {
  enum Kind { case small, medium, large, round, wide }

  let data: WidgetData?
  let forecast: WidgetForecast
  let kind: Kind
  /// Only opacity shows, as on tinted and clear home screens and when locked.
  var flat = false

  var body: some View {
    ZStack {
      layer(.rest)
      #if os(iOS)
        layer(.accent).widgetAccentable()
      #else
        layer(.accent)
      #endif
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(spoken)
  }

  private func layer(_ part: FacePainter.Part) -> some View {
    Canvas { canvas, size in
      FacePainter(
        canvas: canvas, size: size, part: part, forecast: forecast, city: city,
        dark: isDark, flat: flat, miles: data?.miles ?? false
      ).draw(kind)
    }
  }

  var city: String {
    if let name = data?.city?.name, !name.isEmpty { return name }
    return data?.forecast?.reply.location?.name ?? ""
  }

  /// Auto follows the hour, like the app.
  var isDark: Bool {
    switch data?.theme {
    case "dark": true
    case "light": false
    default: forecast.current.map { !$0.isDay } ?? false
    }
  }

  var paper: Color { isDark ? FacePainter.black : FacePainter.white }

  var spoken: String {
    guard let now = forecast.current else { return "Weathur. Open to update." }
    let temp =
      now.temp == nil
      ? "temperature unknown"
      : "\(forecast.temp(now.temp).replacing("°", with: "")) degrees"
    return [city, temp, now.condition, forecast.note].filter { !$0.isEmpty }
      .joined(separator: ", ")
  }
}

struct FacePainter {
  enum Part { case rest, accent }

  static let black = Color(red: 0x1C / 255, green: 0x1C / 255, blue: 0x20 / 255)
  static let white = Color(red: 0xF7 / 255, green: 0xF7 / 255, blue: 0xF7 / 255)

  private static let mid = 0.72, faint = 0.52, ghost = 0.28, track = 0.14, cloud = 0.1,
    tile = 0.06

  let canvas: GraphicsContext
  let size: CGSize
  let part: Part
  let forecast: WidgetForecast
  let city: String
  let dark: Bool
  let flat: Bool
  let miles: Bool

  private var ink: Color { flat ? .white : dark ? Self.white : Self.black }

  /// The greys of `Shades` in `lib/theme/app_theme.dart`.
  private func shade(_ t: Double) -> Color {
    if flat { return .white.opacity(t) }
    func mix(_ a: Double, _ b: Double) -> Double { (a + (b - a) * t) / 255 }
    let (paper, ink) = dark ? ([28.0, 28, 32], [247.0, 247, 247]) : ([247, 247, 247], [28, 28, 32])
    return Color(
      red: mix(paper[0], ink[0]), green: mix(paper[1], ink[1]), blue: mix(paper[2], ink[2]))
  }

  func draw(_ kind: WidgetFace.Kind) {
    guard forecast.current != nil else { return nothing(kind) }
    switch kind {
    case .small:
      scene()
      dial(CGPoint(x: size.width / 2, y: size.height / 2), min(size.width, size.height) / 2 - 5)
    case .medium: medium()
    case .large: large()
    case .round:
      dial(CGPoint(x: size.width / 2, y: size.height / 2), min(size.width, size.height) / 2)
    case .wide: wide()
    }
  }

  private func medium() {
    scene()
    let (w, h) = (size.width, size.height)
    let r = min(h / 2 - 7, w * 0.235)
    dial(CGPoint(x: 12 + r, y: h / 2), r)
    let left = 12 + 2 * r + 16
    let room = w - left - 18
    let top = max(16, (h - 190) / 2)
    let under = heading(left, top, room, forecast.note)
    bars(left, under + 10, room, h - max(16, top) - under - 10)
  }

  private func large() {
    scene()
    let (w, h) = (size.width, size.height)
    let days = forecast.days.prefix(h > 420 ? 5 : 3)
    let count = Double(days.count)
    let row = min(48, (h * 0.46 - 8 * (count - 1)) / max(count, 3))
    let below = days.isEmpty ? 0 : count * row + (count - 1) * 8
    let space = h - below - 16
    let r = min((space - 20) / 2, w * 0.24)
    let middle = 6 + space / 2
    dial(CGPoint(x: 14 + r, y: middle), r)
    let left = 14 + 2 * r + 18
    let room = w - left - 18
    let facts = [("Feels like", forecast.temp(forecast.current?.feels)), ("Wind", wind)]
    // What it feels like has its own row here.
    let note = forecast.note.hasPrefix("Feels like") ? "" : forecast.note
    let high = (note.isEmpty ? 43.0 : 62) + 14 + Double(facts.count) * 22
    var y = heading(left, middle - high / 2, room, note) + 14
    for (label, value) in facts {
      y += 15
      text(label, left, y, 13, "Medium", shade(Self.mid), room * 0.6)
      text(value, left + room, y, 14, "Semibold", ink, room * 0.5, .trailing)
      y += 7
    }
    y = h - below - 16
    for d in days {
      day(d, 16, y, w - 32, row)
      y += row + 8
    }
  }

  /// The rectangle on the Lock Screen.
  private func wide() {
    let r = min(size.height / 2, 36)
    dial(CGPoint(x: r, y: size.height / 2), r)
    let left = 2 * r + 8
    let room = size.width - left
    let y = size.height / 2
    text(city, left, y - 12, 15, "Semibold", ink, room)
    text(forecast.current!.condition, left, y + 5, 13, "Medium", ink, room)
    text(forecast.note, left, y + 22, 13, "Medium", shade(Self.mid), room)
  }

  /// City, condition and the useful line. Returns where they end.
  private func heading(_ x: Double, _ y: Double, _ room: Double, _ note: String) -> Double {
    let condition = forecast.current!.condition
    text(city, x, y + 17, 20, "Bold", ink, room)
    text(condition.isEmpty ? "-" : condition, x, y + 38, 14, "Medium", ink, room)
    if note.isEmpty { return y + 43 }
    text(note, x, y + 57, 14, "Medium", shade(Self.mid), room)
    return y + 62
  }

  /// The next hours, every second one.
  private func bars(_ x: Double, _ y: Double, _ w: Double, _ h: Double) {
    guard h >= 52 else { return }
    let count = min(5, Int(w / 36))
    let shown = stride(from: 2, to: forecast.hours.count, by: 2).prefix(count)
      .map { forecast.hours[$0] }
    let step = w / Double(count)
    let tall = min(h - 34, 48)
    let base = y + h - 17
    for (i, hour) in shown.enumerated() {
      let cx = x + step * (Double(i) + 0.5)
      if let ray = hour.ray {
        let high = 10 + (tall - 10) * ray
        fill(
          Path(
            roundedRect: CGRect(x: cx - 5, y: base - high, width: 10, height: high),
            cornerRadius: 5), shade(hour.isDay ? Self.mid : Self.faint))
        text(
          forecast.temp(hour.temp), cx + 1.5, base - high - 5, 13, "Semibold", ink, step, .center)
      } else {
        text("-", cx, base - 5, 13, "Semibold", ink, step, .center)
      }
      text(
        WidgetForecast.hourLabel(hour.clockHour), cx, y + h - 2, 11, "Medium", shade(Self.mid),
        step - 3, .center)
    }
  }

  private func day(
    _ d: WidgetForecast.DayRange, _ x: Double, _ y: Double, _ w: Double, _ h: Double
  ) {
    fill(
      Path(
        roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: min(h / 2, 20),
        style: .continuous), shade(Self.tile))
    let base = y + h / 2 + 5
    text(d.name, x + 16, base, 15, "Semibold", ink, w * 0.3)
    let from = x + w * 0.52
    let to = x + w - 62
    text(d.low, from - 10, base, 14, "Medium", shade(Self.mid), 40, .trailing)
    text(d.high, to + 12, base, 14, "Semibold", ink, 40)
    let cy = y + h / 2
    let run = to - from - 8
    line(from + 4, cy, from + 4 + run, cy, 8, shade(Self.track))
    line(from + 4 + run * d.from, cy, from + 4 + run * d.to, cy, 8, ink)
  }

  private var wind: String {
    guard let kph = forecast.current?.wind else { return "-" }
    return miles ? "\(Int((kph / 1.609344).rounded())) mph" : "\(Int(kph.rounded())) km/h"
  }

  /// The same measurements as `DialPainter` in `lib/dial/dial_painter.dart`.
  private func dial(_ c: CGPoint, _ r: Double) {
    for (i, h) in forecast.hours.enumerated() {
      guard let length = h.ray else { continue }
      let picked = i == 0
      let a = Double(h.clockHour) * .pi / 12 - .pi / 2
      let end = 0.70 + 0.19 * length + (picked ? 0.04 : 0)
      line(
        c.x + cos(a) * r * 0.64, c.y + sin(a) * r * 0.64,
        c.x + cos(a) * r * end, c.y + sin(a) * r * end,
        r * (picked ? 0.105 : h.clockHour % 3 == 0 ? 0.078 : 0.044),
        picked ? ink : shade(h.isDay ? Self.mid : Self.faint),
        in: picked ? .accent : .rest)
    }
    guard part == .accent else { return }
    func circle(_ x: Double, _ y: Double, _ r: Double) -> Path {
      Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
    }
    let disc = circle(c.x, c.y, r * 0.5)
    let bite = circle(c.x + cos(-0.65) * r * 0.665, c.y + sin(-0.65) * r * 0.665, r * 0.33)
    let night = !forecast.current!.isDay
    canvas.drawLayer { layer in
      layer.fill(disc, with: .color(ink))
      if night {
        var dark = layer
        dark.clip(to: disc)
        dark.blendMode = .destinationOut
        dark.fill(bite, with: .color(.black))
        dark.blendMode = .normal
        dark.fill(bite, with: .color(shade(Self.ghost)))
      }
      // With no second colour to write in, the number is a hole in the disc.
      if flat { layer.blendMode = .destinationOut }
      let size = r * 0.42
      write(
        forecast.temp(forecast.current?.temp), c.x + size * 0.08, c.y + size * 0.36, size, "Bold",
        flat ? .black : dark ? Self.black : Self.white, r * 0.84, .center, on: layer)
    }
  }

  /// Clouds, rain, snow and stars for the current hour, standing still.
  private func scene() {
    guard part == .rest, let now = forecast.current else { return }
    let (w, h) = (size.width, size.height)
    let area = w * h / (170 * 170)
    func dot(_ x: Double, _ y: Double, _ r: Double, _ color: Color) {
      fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), color)
    }
    // Evenly spread, with no visible rows, and the same every time.
    func across(_ i: Int) -> Double {
      w * (0.5 + Double(i) * 0.7548777).truncatingRemainder(dividingBy: 1)
    }
    func down(_ i: Int) -> Double {
      h * (0.5 + Double(i) * 0.5698403).truncatingRemainder(dividingBy: 1)
    }
    if !now.isDay {
      for i in 0..<min(max(Int(16 * area * (1 - now.cloud / 100)), 0), 60) {
        dot(across(i), down(i), i % 4 == 0 ? 1.6 : 0.9, shade(Self.ghost))
      }
    }
    for (x, y, share) in Self.clouds.prefix(Int((now.cloud / 25).rounded())) {
      let scale = min(w, h, 220) * share / 376
      let half = 120 * scale
      let cy = min(max(h * y, half + 2), max(half + 2, h - half - 2))
      // One shape, so its circles don't show where they overlap.
      var shape = Path()
      for (lx, ly, lr) in Self.lobes {
        shape = shape.union(
          Path(
            ellipseIn: CGRect(
              x: w * x + (lx - 188 - lr) * scale, y: cy + (ly - 120 - lr) * scale,
              width: 2 * lr * scale, height: 2 * lr * scale)))
      }
      fill(shape, shade(Self.cloud))
    }
    let falling = Falling(code: now.code)
    guard falling != .nothing else { return }
    for i in 0..<min(Int(24 * area), 70) {
      if falling == .snow {
        dot(across(i), down(i), 2, shade(Self.track))
      } else {
        line(across(i), down(i), across(i) - 3, down(i) + 10, 2, shade(Self.track))
      }
    }
  }

  /// The outlined sun of the app's loading screen.
  private func nothing(_ kind: WidgetFace.Kind) {
    guard part == .accent else { return }
    let (w, h) = (size.width, size.height)
    let words = kind != .round && kind != .wide
    let r = words ? min(min(w, h - 30) / 2 - 10, 72) : min(w, h) / 2
    let c = CGPoint(x: kind == .wide ? r : w / 2, y: words ? (h - 26) / 2 : h / 2)
    canvas.stroke(
      Path(ellipseIn: CGRect(x: c.x - r / 2, y: c.y - r / 2, width: r, height: r)),
      with: .color(ink), lineWidth: r * 0.05)
    for i in 0..<8 {
      let a = (Double(i) + 0.5) * .pi / 4 - .pi / 2
      line(
        c.x + cos(a) * r * 0.7, c.y + sin(a) * r * 0.7, c.x + cos(a) * r * 0.92,
        c.y + sin(a) * r * 0.92, r * 0.13, ink, in: .accent)
    }
    if words {
      write("Open Weathur", c.x, c.y + r + 18, 15, "Semibold", ink, w - 24, .center, on: canvas)
    } else if kind == .wide {
      write(
        "Open Weathur", 2 * r + 8, h / 2 + 5, 15, "Semibold", ink, w - 2 * r - 8, .leading,
        on: canvas)
    }
  }

  private func fill(_ path: Path, _ color: Color) {
    if part == .rest { canvas.fill(path, with: .color(color)) }
  }

  private func line(
    _ x: Double, _ y: Double, _ x2: Double, _ y2: Double, _ width: Double, _ color: Color,
    in owner: Part = .rest
  ) {
    guard part == owner else { return }
    var path = Path()
    path.move(to: CGPoint(x: x, y: y))
    path.addLine(to: CGPoint(x: x2, y: y2))
    canvas.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
  }

  private func text(
    _ value: String, _ x: Double, _ y: Double, _ size: Double, _ weight: String, _ color: Color,
    _ room: Double, _ align: HorizontalAlignment = .leading
  ) {
    if part == .rest { write(value, x, y, size, weight, color, room, align, on: canvas) }
  }

  /// One line on the baseline `y` that shrinks a little, then ends in dots, to
  /// stay inside `room`.
  private func write(
    _ value: String, _ x: Double, _ y: Double, _ size: Double, _ weight: String, _ color: Color,
    _ room: Double, _ align: HorizontalAlignment, on canvas: GraphicsContext
  ) {
    func resolve(_ s: String, _ size: Double) -> (GraphicsContext.ResolvedText, CGSize) {
      let t = canvas.resolve(
        Text(s).font(.custom("ClashDisplay-\(weight)", fixedSize: size).monospacedDigit())
          .foregroundStyle(color))
      return (t, t.measure(in: CGSize(width: 10_000, height: 1000)))
    }
    var (shown, box) = resolve(value, size)
    if box.width > room {
      let fitted = size * max(room / box.width, 0.8)
      var words = value
      (shown, box) = resolve(words, fitted)
      while box.width > room + 0.5, words.count > 1 {
        words = words.dropLast(words.hasSuffix("…") ? 2 : 1)
          .trimmingCharacters(in: .whitespaces) + "…"
        (shown, box) = resolve(words, fitted)
      }
    }
    let left = align == .leading ? x : align == .trailing ? x - box.width : x - box.width / 2
    let baseline = shown.firstBaseline(in: box)
    canvas.draw(shown, in: CGRect(origin: CGPoint(x: left, y: y - baseline), size: box))
  }

  /// Centre as a share of the widget, width as a share of its short side.
  private static let clouds = [
    (0.90, 0.20, 0.62), (0.06, 0.86, 0.52), (0.46, 0.92, 0.36), (0.34, 0.10, 0.40),
  ]
  private static let lobes: [(Double, Double, Double)] = [
    (106, 88, 73), (224, 87, 87), (81, 157, 81), (193, 157, 83), (296, 159, 80),
  ]
}
