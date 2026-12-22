import Foundation

/// What the app last handed over. See `lib/data/widget_sync.dart`.
struct WidgetData: Codable {
  struct City: Codable {
    var key: String
    var query: String
    var name: String
  }

  struct Saved: Codable {
    /// Milliseconds since 1970.
    var fetched: Double
    var reply: Reply
  }

  var city: City?
  var fahrenheit: Bool
  var miles: Bool
  var theme: String
  var apiKey: String
  /// A `Saved`, as text.
  var saved: String?

  var forecast: Saved? {
    guard let saved else { return nil }
    return try? JSONDecoder().decode(Saved.self, from: Data(saved.utf8))
  }

  /// This, with `other`'s forecast if that is newer and for the same city.
  func keepingNewer(than other: WidgetData?) -> WidgetData {
    guard let other, other.city?.key == city?.key, let theirs = other.forecast,
      theirs.fetched > (forecast?.fetched ?? 0)
    else { return self }
    var copy = self
    copy.saved = other.saved
    return copy
  }
}

/// The parts of a weather reply that widgets read. Anything may be missing.
struct Reply: Codable {
  struct Place: Codable { var name: String? }
  struct Condition: Codable {
    var text: String?
    var code: Int?
  }
  struct Reading: Codable {
    var time_epoch: Double?
    var last_updated_epoch: Double?
    var time: String?
    var temp_c: Double?
    var feelslike_c: Double?
    var wind_kph: Double?
    var cloud: Double?
    var is_day: Int?
    var condition: Condition?
  }
  struct Day: Codable {
    struct Range: Codable {
      var mintemp_c: Double?
      var maxtemp_c: Double?
    }
    var date: String?
    var day: Range?
    var hour: [Reading]?
  }
  struct Days: Codable { var forecastday: [Day]? }

  var location: Place?
  var current: Reading?
  var forecast: Days?
}

/// The file the app and its widgets share. Holds the weather key, so it stays
/// out of backups.
enum WidgetStore {
  private static var file: URL? {
    guard let group = Bundle.main.object(forInfoDictionaryKey: "WeathurAppGroup") as? String
    else { return nil }
    return FileManager.default
      .containerURL(forSecurityApplicationGroupIdentifier: group)?
      .appendingPathComponent("widgets.json")
  }

  static func load() -> WidgetData? {
    guard let file, let data = try? Data(contentsOf: file) else { return nil }
    return try? JSONDecoder().decode(WidgetData.self, from: data)
  }

  static func save(_ data: WidgetData) throws {
    guard var file else { throw CocoaError(.fileNoSuchFile) }
    let text = try JSONEncoder().encode(data.keepingNewer(than: load()))
    try text.write(
      to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try file.setResourceValues(values)
  }
}
