import AppIntents
import SwiftUI
import WidgetKit

// MARK: - Data written by the app (see lib/widget_bridge.dart)

struct SavedCounter: Codable, Identifiable {
  struct Colors: Codable {
    let background: Int64
    let foreground: Int64
  }

  let id: String
  let label: String
  let count: Int
  let lastPressed: Int64?
  let light: Colors
  let dark: Colors

  static let sample = SavedCounter(
    id: "sample", label: "Coffee", count: 2, lastPressed: nil,
    light: Colors(background: 0xFFFF_DCC6, foreground: 0xFF31_1300),
    dark: Colors(background: 0xFF72_3600, foreground: 0xFFFF_DCC6))

  static func load() -> [SavedCounter] {
    guard
      let json = UserDefaults(suiteName: "group.thexad.counter")?
        .string(forKey: "counters"),
      let data = json.data(using: .utf8),
      let counters = try? JSONDecoder().decode([SavedCounter].self, from: data)
    else { return [] }
    return counters
  }

  /// The same wording as the app (lib/time_format.dart).
  func timeSince(at now: Date) -> String {
    guard let lastPressed else { return "" }
    let seconds = now.timeIntervalSince1970 - Double(lastPressed) / 1000
    let minutes = Int(seconds / 60)
    if minutes < 1 { return "<1 min ago" }
    if minutes < 60 { return "\(minutes) min ago" }
    let hours = minutes / 60
    if hours < 24 {
      return minutes % 60 == 0 ? "\(hours) h ago" : "\(hours) h \(minutes % 60) min ago"
    }
    let days = hours / 24
    func plural(_ n: Int, _ unit: String) -> String {
      "\(n) \(unit)\(n == 1 ? "" : "s") ago"
    }
    if days < 14 { return plural(days, "day") }
    if days < 60 { return plural(days / 7, "week") }
    if days < 730 { return plural(days / 30, "month") }
    return plural(days / 365, "year")
  }
}

extension Color {
  init(argb: Int64) {
    self.init(
      .sRGB,
      red: Double((argb >> 16) & 0xFF) / 255,
      green: Double((argb >> 8) & 0xFF) / 255,
      blue: Double(argb & 0xFF) / 255,
      opacity: Double((argb >> 24) & 0xFF) / 255)
  }
}

/// Redraw each minute for an hour, then each quarter hour, so that
/// "5 min ago" stays right. The app reloads sooner when anything changes.
private func refreshDates(from now: Date) -> [Date] {
  let minutes = Array(0..<60) + Array(stride(from: 60, through: 12 * 60, by: 15))
  return minutes.map { now.addingTimeInterval(Double($0) * 60) }
}

// MARK: - Choosing a counter for the small widget

struct CounterEntity: AppEntity {
  static var typeDisplayRepresentation: TypeDisplayRepresentation = "Counter"
  static var defaultQuery = CounterQuery()

  let id: String
  let label: String

  var displayRepresentation: DisplayRepresentation {
    DisplayRepresentation(title: "\(label)")
  }
}

struct CounterQuery: EntityQuery {
  private var all: [CounterEntity] {
    SavedCounter.load().map { CounterEntity(id: $0.id, label: $0.label) }
  }

  func entities(for identifiers: [String]) async throws -> [CounterEntity] {
    all.filter { identifiers.contains($0.id) }
  }

  func suggestedEntities() async throws -> [CounterEntity] { all }

  func defaultResult() async -> CounterEntity? { all.first }
}

struct SelectCounterIntent: WidgetConfigurationIntent {
  static var title: LocalizedStringResource = "Choose counter"
  static var description = IntentDescription("The counter this widget shows.")

  @Parameter(title: "Counter")
  var counter: CounterEntity?
}

// MARK: - Timelines

struct OneEntry: TimelineEntry {
  let date: Date
  let counter: SavedCounter?
}

struct OneProvider: AppIntentTimelineProvider {
  private func counter(for intent: SelectCounterIntent) -> SavedCounter? {
    let all = SavedCounter.load()
    guard let chosen = intent.counter else { return all.first }
    return all.first { $0.id == chosen.id }
  }

  func placeholder(in context: Context) -> OneEntry {
    OneEntry(date: .now, counter: .sample)
  }

  func snapshot(for intent: SelectCounterIntent, in context: Context) async -> OneEntry {
    OneEntry(
      date: .now,
      counter: counter(for: intent) ?? (context.isPreview ? .sample : nil))
  }

  func timeline(for intent: SelectCounterIntent, in context: Context) async -> Timeline<OneEntry> {
    let counter = counter(for: intent)
    return Timeline(
      entries: refreshDates(from: .now).map { OneEntry(date: $0, counter: counter) },
      policy: .atEnd)
  }
}

struct ManyEntry: TimelineEntry {
  let date: Date
  let counters: [SavedCounter]
}

struct ManyProvider: TimelineProvider {
  func placeholder(in context: Context) -> ManyEntry {
    ManyEntry(date: .now, counters: [.sample])
  }

  func getSnapshot(in context: Context, completion: @escaping (ManyEntry) -> Void) {
    let counters = SavedCounter.load()
    completion(
      ManyEntry(
        date: .now,
        counters: counters.isEmpty && context.isPreview ? [.sample] : counters))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<ManyEntry>) -> Void) {
    let counters = SavedCounter.load()
    completion(
      Timeline(
        entries: refreshDates(from: .now).map { ManyEntry(date: $0, counters: counters) },
        policy: .atEnd))
  }
}

// MARK: - Views

private struct CounterFace: View {
  let counter: SavedCounter
  let date: Date
  let foreground: Color
  var compact = false

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Text(counter.label)
        .font(compact ? .caption : .headline)
        .lineLimit(1)
      Spacer(minLength: 0)
      Text("\(counter.count)")
        .font(.system(size: compact ? 24 : 54, weight: .semibold, design: .rounded))
        .monospacedDigit()
        .minimumScaleFactor(0.4)
        .lineLimit(1)
      // A space keeps the line, so the count does not move on the first tap.
      Text(counter.lastPressed == nil ? " " : counter.timeSince(at: date))
        .font(compact ? .caption2 : .caption)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
    .foregroundStyle(foreground)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .accessibilityElement(children: .combine)
  }
}

private struct OneView: View {
  @Environment(\.colorScheme) private var scheme
  let entry: OneEntry

  var body: some View {
    if let counter = entry.counter {
      let colors = scheme == .dark ? counter.dark : counter.light
      CounterFace(counter: counter, date: entry.date, foreground: Color(argb: colors.foreground))
        .containerBackground(Color(argb: colors.background), for: .widget)
    } else {
      Text("Add a counter in the app")
        .font(.callout)
        .multilineTextAlignment(.center)
        .containerBackground(.fill.tertiary, for: .widget)
    }
  }
}

private struct ManyView: View {
  @Environment(\.colorScheme) private var scheme
  @Environment(\.widgetFamily) private var family
  let entry: ManyEntry

  var body: some View {
    let rows = family == .systemLarge ? 4 : 2
    let shown = Array(entry.counters.prefix(rows * 2))
    Group {
      if shown.isEmpty {
        Text("Add a counter in the app").font(.callout)
      } else {
        VStack(spacing: 6) {
          ForEach(0..<rows, id: \.self) { row in
            HStack(spacing: 6) {
              ForEach(0..<2, id: \.self) { column in
                tile(shown, at: row * 2 + column)
              }
            }
          }
        }
      }
    }
    .containerBackground(.background, for: .widget)
  }

  @ViewBuilder
  private func tile(_ counters: [SavedCounter], at index: Int) -> some View {
    if index < counters.count {
      let counter = counters[index]
      let colors = scheme == .dark ? counter.dark : counter.light
      CounterFace(
        counter: counter, date: entry.date,
        foreground: Color(argb: colors.foreground), compact: true
      )
      .padding(.horizontal, 10)
      .padding(.vertical, 6)
      .background(Color(argb: colors.background), in: ContainerRelativeShape())
    } else {
      Color.clear
    }
  }
}

// MARK: - Widgets

struct OneCounterWidget: Widget {
  var body: some WidgetConfiguration {
    AppIntentConfiguration(
      kind: "OneCounter", intent: SelectCounterIntent.self, provider: OneProvider()
    ) { entry in
      OneView(entry: entry)
    }
    .configurationDisplayName("One counter")
    .description("A count and how long since the last tap.")
    .supportedFamilies([.systemSmall])
  }
}

struct ManyCountersWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "ManyCounters", provider: ManyProvider()) { entry in
      ManyView(entry: entry)
    }
    .configurationDisplayName("Counters")
    .description("Your first few counters at a glance.")
    .supportedFamilies([.systemMedium, .systemLarge])
  }
}

@main
struct CounterWidgets: WidgetBundle {
  var body: some Widget {
    OneCounterWidget()
    ManyCountersWidget()
  }
}
