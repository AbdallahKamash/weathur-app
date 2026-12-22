// Checks the widgets' forecast against the app's, and draws every widget, on a
// Mac. Run with `ios/Tools/check_widgets.sh [folder for pictures]`.
import CoreText
import SwiftUI

struct Cases: Decodable {
  struct Hour: Decodable { var hour, temp: String; var day: Bool; var ray: Double? }
  struct Day: Decodable { var name, low, high: String; var from, to: Double }
  struct Case: Decodable {
    var name, reply, condition, note: String
    var now, fetched: Double
    var fahrenheit: Bool
    var hours: [Hour]
    var days: [Day]
  }
  var replies: [String: Reply]
  var cases: [Case]
}

let root = URL(filePath: CommandLine.arguments[1])
let file = try JSONDecoder().decode(
  Cases.self, from: Data(contentsOf: root.appending(path: "test/fixtures/widget_cases.json")))
var failures = 0
func same<T: Equatable>(_ a: T, _ b: T, _ what: String) {
  if a != b { failures += 1; print("FAIL \(what): \(a), expected \(b)") }
}
func thousandths(_ v: Double?) -> Int { v.map { Int(($0 * 1000).rounded()) } ?? -1 }

for c in file.cases {
  let f = WidgetForecast(
    .init(fetched: c.fetched, reply: file.replies[c.reply]!),
    now: Date(timeIntervalSince1970: c.now / 1000), fahrenheit: c.fahrenheit)
  same(f.hours.map { WidgetForecast.hourLabel($0.clockHour) }, c.hours.map(\.hour), "\(c.name) hours")
  same(f.hours.map { f.temp($0.temp) }, c.hours.map(\.temp), "\(c.name) temperatures")
  same(f.hours.map(\.isDay), c.hours.map(\.day), "\(c.name) day")
  same(f.hours.map { thousandths($0.ray) }, c.hours.map { thousandths($0.ray) }, "\(c.name) rays")
  same(f.current?.condition ?? "", c.condition, "\(c.name) condition")
  same(f.note, c.note, "\(c.name) note")
  same(
    f.days.map { [$0.name, $0.low, $0.high] }, c.days.map { [$0.name, $0.low, $0.high] },
    "\(c.name) days")
  same(
    f.days.map { [thousandths($0.from), thousandths($0.to)] },
    c.days.map { [thousandths($0.from), thousandths($0.to)] }, "\(c.name) bars")
}

func data(_ city: String, _ fetched: Int) -> WidgetData {
  WidgetData(
    city: .init(key: city, query: city, name: city), fahrenheit: false, miles: false,
    theme: "system", apiKey: "", saved: "{\"fetched\":\(fetched),\"reply\":{}}")
}
same(data("a", 10).keepingNewer(than: data("a", 20)).forecast?.fetched, 20, "keeps the newer")
same(data("a", 30).keepingNewer(than: data("a", 20)).forecast?.fetched, 30, "takes the newer")
same(data("b", 10).keepingNewer(than: data("a", 20)).forecast?.fetched, 10, "another city")
print(failures == 0 ? "\(file.cases.count) cases match the app" : "\(failures) failures")

if CommandLine.arguments.count > 3 {
  for w in ["Bold", "Semibold", "Medium"] {
    CTFontManagerRegisterFontsForURL(
      root.appending(path: "assets/fonts/ClashDisplay/ClashDisplay-\(w).otf") as CFURL, .process, nil)
  }
  struct Sample: Decodable { var name: String; var now: Double; var data: WidgetData }
  struct Samples: Decodable { var cases: [Sample] }
  let samples = try JSONDecoder().decode(
    Samples.self, from: Data(contentsOf: URL(filePath: CommandLine.arguments[3])))
  let sizes: [(WidgetFace.Kind, Double, Double)] = [
    (.small, 170, 170), (.medium, 364, 170), (.large, 364, 382), (.round, 76, 76), (.wide, 172, 76),
  ]
  try await MainActor.run {
    let sheet = VStack(alignment: .leading, spacing: 20) {
      ForEach(samples.cases, id: \.name) { s in
        ForEach([false, true], id: \.self) { flat in
          HStack(alignment: .top, spacing: 20) {
            ForEach(0..<5) { i in
              let (kind, w, h) = sizes[i]
              let locked = i > 2
              if !(locked && !flat) {
                let face = WidgetFace(
                  data: s.data,
                  forecast: WidgetForecast(
                    s.data.forecast, now: Date(timeIntervalSince1970: s.now / 1000), fahrenheit: false),
                  kind: kind, flat: flat || locked)
                face.frame(width: w, height: h)
                  .background(flat ? AnyShapeStyle(locked ? .clear : .white.opacity(0.12)) : AnyShapeStyle(face.paper))
                  .clipShape(.rect(cornerRadius: locked ? 0 : 26, style: .continuous))
              }
            }
          }
        }
      }
    }
    .padding(20).background(Color(red: 0.3, green: 0.38, blue: 0.48))
    let renderer = ImageRenderer(content: sheet)
    renderer.scale = 1.3
    let rep = NSBitmapImageRep(cgImage: renderer.cgImage!)
    try rep.representation(using: .png, properties: [:])!
      .write(to: URL(filePath: CommandLine.arguments[2]))
  }
}
exit(failures == 0 ? 0 : 1)
