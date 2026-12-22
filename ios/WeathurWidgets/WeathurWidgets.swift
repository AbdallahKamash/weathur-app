import SwiftUI
import WidgetKit

@main
struct WeathurWidgets: WidgetBundle {
  var body: some Widget {
    WeathurWidget()
  }
}

struct WeathurWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "Weathur", provider: Provider()) { entry in
      WidgetView(entry: entry)
    }
    .configurationDisplayName("Weathur")
    .description("The next 24 hours in one dial.")
    .supportedFamilies([
      .systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular,
      .accessoryInline,
    ])
    .contentMarginsDisabled()
  }
}

struct Entry: TimelineEntry {
  let date: Date
  let data: WidgetData?
  let forecast: WidgetForecast

  init(date: Date, data: WidgetData?, saved: WidgetData.Saved?) {
    self.date = date
    self.data = data
    forecast = WidgetForecast(saved, now: date, fahrenheit: data?.fahrenheit ?? false)
  }
}

struct Provider: TimelineProvider {
  func placeholder(in context: Context) -> Entry { stored(.now) }

  func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
    completion(stored(.now))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
    Task {
      let data = await Download.freshData()
      let saved = data?.forecast
      let now = Date.now
      // Each hour starts on the hour where the city is, which can be at :30.
      let starts = (saved?.reply.forecast?.forecastday ?? []).flatMap { $0.hour ?? [] }
        .compactMap(\.time_epoch).map(Date.init(timeIntervalSince1970:))
        .filter { $0 > now }
      let entries = ([now] + starts.prefix(12)).map { Entry(date: $0, data: data, saved: saved) }
      let old = now.timeIntervalSince1970 - (saved?.fetched ?? 0) / 1000 >= 3600
      // Sooner after a failed download.
      let next = old ? now.addingTimeInterval(1800) : max(
        now.addingTimeInterval(900), Date(timeIntervalSince1970: saved!.fetched / 1000 + 3660))
      completion(Timeline(entries: entries, policy: .after(next)))
    }
  }

  private func stored(_ now: Date) -> Entry {
    let data = WidgetStore.load()
    return Entry(date: now, data: data, saved: data?.forecast)
  }
}

enum Download {
  /// The shared data, with a new forecast if the last one is over an hour old
  /// and the download works.
  static func freshData() async -> WidgetData? {
    guard let data = WidgetStore.load() else { return nil }
    let now = Date.now.timeIntervalSince1970 * 1000
    guard let city = data.city, !data.apiKey.isEmpty,
      now - (data.forecast?.fetched ?? 0) >= 3_600_000
    else { return data }
    var address = URLComponents(string: "https://api.weatherapi.com/v1/forecast.json")!
    address.queryItems = [
      URLQueryItem(name: "key", value: data.apiKey), URLQueryItem(name: "q", value: city.query),
      URLQueryItem(name: "days", value: "5"), URLQueryItem(name: "aqi", value: "no"),
      URLQueryItem(name: "alerts", value: "no"),
    ]
    // A plus sign would otherwise arrive as a space.
    address.percentEncodedQuery = address.percentEncodedQuery?.replacing("+", with: "%2B")
    let request = URLRequest(
      url: address.url!, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
    guard
      let (body, response) = try? await URLSession(configuration: .ephemeral).data(for: request),
      (response as? HTTPURLResponse)?.statusCode == 200,
      let reply = try? JSONDecoder().decode(Reply.self, from: body)
    else { return data }
    let saved = WidgetData.Saved(fetched: now.rounded(), reply: reply)
    // A broken reply must not replace a good forecast.
    guard !WidgetForecast(saved, now: .now, fahrenheit: false).hours.isEmpty,
      let text = try? JSONEncoder().encode(saved)
    else { return data }
    // The city or settings may have changed during the download.
    guard var latest = WidgetStore.load() else { return data }
    guard latest.city?.key == city.key else { return latest }
    latest.saved = String(decoding: text, as: UTF8.self)
    try? WidgetStore.save(latest)
    return latest
  }
}

struct WidgetView: View {
  @Environment(\.widgetFamily) private var family
  @Environment(\.widgetRenderingMode) private var mode
  let entry: Entry

  var body: some View {
    if family == .accessoryInline {
      Label(line, systemImage: symbol)
        .containerBackground(.clear, for: .widget)
    } else {
      let face = WidgetFace(
        data: entry.data, forecast: entry.forecast, kind: kind, flat: mode != .fullColor)
      face.containerBackground(face.paper, for: .widget)
    }
  }

  private var kind: WidgetFace.Kind {
    switch family {
    case .systemMedium: .medium
    case .systemLarge: .large
    case .accessoryCircular: .round
    case .accessoryRectangular: .wide
    default: .small
    }
  }

  private var line: String {
    guard let now = entry.forecast.current else { return "Open Weathur" }
    let note = entry.forecast.note
    return [entry.forecast.temp(now.temp), note.isEmpty ? now.condition : note]
      .filter { !$0.isEmpty }.joined(separator: " ")
  }

  private var symbol: String {
    guard let now = entry.forecast.current else { return "sun.max" }
    switch Falling(code: now.code) {
    case .rain: return "cloud.rain"
    case .snow: return "cloud.snow"
    case .nothing: return now.cloud > 60 ? "cloud" : now.isDay ? "sun.max" : "moon"
    }
  }
}
