import WidgetKit
import SwiftUI
import UIKit

struct ScheduleEntry: TimelineEntry {
    let date: Date
    let state: ScheduleState
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> ScheduleEntry {
        ScheduleEntry(date: Date(), state: School.state(at: Date()))
    }
    func getSnapshot(in context: Context, completion: @escaping (ScheduleEntry) -> Void) {
        completion(ScheduleEntry(date: Date(), state: School.state(at: Date())))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<ScheduleEntry>) -> Void) {
        let now = Date()
        let dates = [now] + School.boundaries(after: now, days: 7)
        let entries = dates.map { ScheduleEntry(date: $0, state: School.state(at: $0)) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

extension Color {
    static let widgetBg = Color(UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.055, green: 0.078, blue: 0.141, alpha: 1)
            : UIColor(red: 0.957, green: 0.969, blue: 0.984, alpha: 1)
    })
    static let pen = Color(UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.56, green: 0.69, blue: 1.0, alpha: 1)
            : UIColor(red: 0.122, green: 0.31, blue: 0.847, alpha: 1)
    })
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

struct Countdown: View {
    let target: Date
    let now: Date
    var body: some View {
        if target.timeIntervalSince(now) > 86_400 {
            Text(target, style: .relative)
        } else {
            Text(target, style: .timer)
        }
    }
}

struct RowView: View {
    let row: RowData
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(row.tag) · \(row.text)")
                .font(.caption)
                .fontWeight(row.current ? .bold : .regular)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(row.time)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}

struct WidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: ScheduleEntry

    var s: ScheduleState { entry.state }

    var big: some View {
        Countdown(target: s.target, now: entry.date)
            .font(.system(size: 30, weight: .bold, design: .rounded))
            .monospacedDigit()
            .foregroundColor(.pen)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    var body: some View {
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text(s.title).font(.caption.bold()).lineLimit(1)
                Countdown(target: s.target, now: entry.date)
                    .font(.system(.title3, design: .rounded).bold())
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(s.caption).font(.caption2).lineLimit(1)
            }
        case .systemSmall:
            VStack(alignment: .leading, spacing: 4) {
                Text(s.title).font(.caption.bold()).lineLimit(2).minimumScaleFactor(0.7)
                big
                Text(s.caption).font(.caption2).foregroundColor(.secondary).lineLimit(1)
                Spacer(minLength: 0)
                if let r = s.rows.first(where: { !$0.current }) {
                    RowView(row: r)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .widgetBackground(.widgetBg)
        default:
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(s.title).font(.footnote.bold()).lineLimit(2).minimumScaleFactor(0.7)
                    big
                    Text(s.caption).font(.caption2).foregroundColor(.secondary).lineLimit(2)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(s.rows) { RowView(row: $0) }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .widgetBackground(.widgetBg)
        }
    }
}

@main
struct ScheduleWidget: Widget {
    let kind = "ScheduleWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            WidgetView(entry: entry)
        }
        .configurationDisplayName("Расписание")
        .description("Текущий урок, следующие уроки и время до звонка.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}
