import WidgetKit
import SwiftUI
import UIKit

struct ScheduleEntry: TimelineEntry {
    let date: Date
    let state: ScheduleState
    let cfg: Config
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> ScheduleEntry {
        ScheduleEntry(date: Date(), state: School.state(at: Date()), cfg: Config())
    }
    func getSnapshot(in context: Context, completion: @escaping (ScheduleEntry) -> Void) {
        completion(ScheduleEntry(date: Date(), state: School.state(at: Date()), cfg: ConfigStore.load()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<ScheduleEntry>) -> Void) {
        let now = Date()
        let cfg = ConfigStore.load()
        let dates = [now] + School.boundaries(after: now, days: 7)
        let entries = dates.map { ScheduleEntry(date: $0, state: School.state(at: $0), cfg: cfg) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

extension View {
    @ViewBuilder func widgetBackground(_ color: Color) -> some View {
        if #available(iOS 17.0, *) {
            self.containerBackground(color, for: .widget)
        } else {
            self.padding().background(color)
        }
    }
}

struct WidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    let entry: ScheduleEntry

    var body: some View {
        if family == .accessoryRectangular {
            let s = entry.state
            VStack(alignment: .leading, spacing: 1) {
                Text(s.title).font(.caption.bold()).lineLimit(1)
                Text(s.target, style: .timer)
                    .font(.system(.title3, design: .rounded).bold())
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(s.caption).font(.caption2).lineLimit(1)
            }
        } else {
            ScheduleView(state: entry.state, now: entry.date, cfg: entry.cfg, family: family)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .widgetBackground(Themes.palette(entry.cfg.theme, accent: entry.cfg.accent).bg)
        }
    }
}

@main
struct ScheduleWidget: Widget {
    let kind = "ScheduleWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            WidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Расписание")
        .description("Текущий урок, следующие уроки и время до звонка.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
    }
}
