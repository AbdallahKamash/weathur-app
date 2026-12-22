import Foundation

enum Falling {
  case nothing, rain, snow

  /// The same codes as `fallingFor` in `lib/widgets/sky.dart`.
  init(code: Int) {
    switch code {
    case 1066, 1114, 1117, 1255, 1258, 1279, 1282, 1210...1225: self = .snow
    case 1063, 1069, 1072, 1204, 1207, 1237, 1240, 1243, 1246, 1249, 1252, 1261,
      1264, 1273, 1276, 1150...1201:
      self = .rain
    default: self = .nothing
    }
  }

  var word: String { self == .snow ? "Snow" : "Rain" }
}

/// What a widget shows at a moment, by the same rules as the app.
struct WidgetForecast {
  /// One ray. `ray` is 0 to 1, or nil when the temperature is missing.
  struct Hour {
    let epoch: Double
    let clockHour: Int
    let ray: Double?
    let temp: Double?
    let feels: Double?
    let wind: Double?
    let cloud: Double
    let isDay: Bool
    let condition: String
    let code: Int
  }

  struct DayRange: Identifiable {
    let id: String
    let name: String
    let low: String
    let high: String
    let from: Double
    let to: Double
  }

  private(set) var hours: [Hour] = []
  private(set) var days: [DayRange] = []
  private(set) var note = ""
  let fahrenheit: Bool

  var current: Hour? { hours.first }

  init(_ saved: WidgetData.Saved?, now: Date, fahrenheit: Bool) {
    self.fahrenheit = fahrenheit
    let list = (saved?.reply.forecast?.forecastday ?? [])
      .filter { Self.date($0.date ?? "") != nil }
    let all = list.flatMap { $0.hour ?? [] }.filter {
      $0.time_epoch != nil
        && ($0.time ?? "").wholeMatch(of: #/\d{4}-\d\d-\d\d \d\d:\d\d/#) != nil
    }
    let second = now.timeIntervalSince1970.rounded(.down)
    guard let saved, let last = all.last?.time_epoch, second < last + 3600,
      let start = all.lastIndex(where: { $0.time_epoch! <= second })
    else { return }

    let next = Array(all[start...].prefix(24))
    var readings = next
    if let live = saved.reply.current, second - (live.last_updated_epoch ?? 0) < 3600 {
      readings[0] = live
    }
    let known = readings.compactMap(\.temp_c)
    let low = known.min() ?? 0
    let spread = max((known.max() ?? 0) - low, 4)
    hours = zip(next, readings).map { slot, r in
      Hour(
        epoch: slot.time_epoch!,
        clockHour: Int(slot.time!.dropFirst(11).prefix(2))!,
        ray: r.temp_c.map { ($0 - low) / spread },
        temp: r.temp_c, feels: r.feelslike_c, wind: r.wind_kph, cloud: r.cloud ?? 0,
        isDay: r.is_day != 0,
        condition: (r.condition?.text ?? "").trimmingCharacters(in: .whitespaces),
        code: r.condition?.code ?? 1000)
    }
    days = ranges(list, today: Self.date(String(all[start].time!.prefix(10)))!)
    note = noteFor(age: now.timeIntervalSince1970 - saved.fetched / 1000)
  }

  func temp(_ c: Double?) -> String {
    guard let c else { return "-" }
    // Halves away from zero, as in Dart.
    return "\(Int((fahrenheit ? c * 9 / 5 + 32 : c).rounded()))°"
  }

  static func hourLabel(_ h: Int) -> String {
    "\(h % 12 == 0 ? 12 : h % 12) \(h < 12 ? "AM" : "PM")"
  }

  private func ranges(_ list: [Reply.Day], today: Date) -> [DayRange] {
    let shown = list.filter { Self.date($0.date!)! >= today }
    let low = shown.compactMap { $0.day?.mintemp_c }.min() ?? 0
    let high = shown.compactMap { $0.day?.maxtemp_c }.max()
    let spread = high.map { max($0 - low, 1) } ?? 1
    return shown.map { d in
      let date = Self.date(d.date!)!
      let away = Int((date.timeIntervalSince(today) / 86400).rounded())
      let weekday = Self.calendar.component(.weekday, from: date) - 1
      return DayRange(
        id: d.date!,
        name: away == 0
          ? "Today"
          : away == 1
            ? "Tomorrow" : ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][weekday],
        low: temp(d.day?.mintemp_c), high: temp(d.day?.maxtemp_c),
        from: ((d.day?.mintemp_c ?? low) - low) / spread,
        to: ((d.day?.maxtemp_c ?? low) - low) / spread)
    }
  }

  private func noteFor(age: TimeInterval) -> String {
    let old = Int(age / 3600)
    if old >= 3 {
      return "Updated "
        + (old < 24 ? "\(old) h ago" : old < 48 ? "yesterday" : "\(old / 24) days ago")
    }
    let now = Falling(code: hours[0].code)
    for h in hours.prefix(12).dropFirst() {
      let then = Falling(code: h.code)
      if then == now { continue }
      return now == .nothing
        ? "\(then.word) at \(Self.hourLabel(h.clockHour))"
        : "\(now.word) until \(Self.hourLabel(h.clockHour))"
    }
    return hours[0].feels.map { "Feels like \(temp($0))" } ?? ""
  }

  // UTC, so the phone's own clock changes cannot shorten a day.
  private static let calendar: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
  }()

  private static func date(_ text: String) -> Date? {
    let p = text.split(separator: "-").compactMap { Int($0) }
    guard text.count == 10, p.count == 3 else { return nil }
    return calendar.date(from: DateComponents(year: p[0], month: p[1], day: p[2]))
  }
}
