import SwiftUI
import WidgetKit

/// Общий вид для виджета и для предпросмотра в приложении.
struct ScheduleView: View {
    let state: ScheduleState
    let now: Date
    let cfg: Config
    let family: WidgetFamily

    private var pal: Palette { Themes.palette(cfg.theme, accent: cfg.accent) }

    private var design: Font.Design {
        switch cfg.font {
        case "serif": return .serif
        case "mono": return .monospaced
        default: return .rounded
        }
    }

    private func f(_ size: CGFloat, _ w: Font.Weight = .regular) -> Font {
        .system(size: size * CGFloat(cfg.scale), weight: w, design: design)
    }

    private var ring: Color {
        switch state.kind {
        case .lesson:
            return (state.warn && cfg.smartColors) ? Color(UIColor(hex: "F08C00")) : pal.pen
        case .pause:
            return cfg.smartColors ? Color(UIColor(hex: "16A37A")) : pal.pen
        case .idle:
            return pal.muted
        }
    }

    private func countdown(_ size: CGFloat) -> some View {
        let far = state.target.timeIntervalSince(now) > 86_400
        let t = far ? Text(state.target, style: .relative) : Text(state.target, style: .timer)
        return t.font(f(size, .bold))
            .monospacedDigit()
            .foregroundColor(ring)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var bar: some View {
        if cfg.showProgress, let r = state.progress {
            ProgressView(timerInterval: r, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
                .tint(ring)
        }
    }

    private func dot(_ d: Int) -> some View {
        Circle()
            .fill(d == 0 ? pal.pen : Color.clear)
            .overlay(Circle().stroke(d == 1 ? ring : pal.muted.opacity(0.5), lineWidth: 1.5))
            .frame(width: d == 1 ? 11 : 8, height: d == 1 ? 11 : 8)
    }

    private var dotsView: some View {
        HStack(spacing: 6) {
            ForEach(Array(state.dots.enumerated()), id: \.offset) { item in
                dot(item.element)
            }
        }
    }

    private func emojiPrefix(_ r: RowData) -> String {
        (cfg.emoji && !r.emoji.isEmpty) ? r.emoji + " " : ""
    }

    private func rowCompact(_ r: RowData) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(r.tag) · \(emojiPrefix(r))\(r.text)")
                .font(f(12, r.status == 1 ? .bold : .regular))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(r.time)
                .font(f(10))
                .foregroundColor(pal.muted)
        }
    }

    private func rowWide(_ r: RowData) -> some View {
        HStack(spacing: 6) {
            Text("\(r.id)")
                .font(f(12))
                .foregroundColor(pal.muted)
                .frame(width: 14 * CGFloat(cfg.scale), alignment: .leading)
            Text(emojiPrefix(r) + r.subject)
                .font(f(13, r.status == 1 ? .bold : .regular))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            Text(r.time)
                .font(f(11))
                .foregroundColor(pal.muted)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(r.status == 1 ? pal.mark : Color.clear)
        .cornerRadius(7)
        .opacity(r.status == 0 ? 0.45 : 1)
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(f(10)).foregroundColor(pal.muted).lineLimit(1).minimumScaleFactor(0.7)
            Text(value).font(f(14, .semibold)).lineLimit(1).minimumScaleFactor(0.6)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(pal.ink.opacity(0.07))
        .cornerRadius(10)
    }

    private var shownRows: [RowData] {
        if cfg.showList { return state.rows }
        if cfg.showNext, let r = state.rows.first(where: { $0.status != 1 }) { return [r] }
        return []
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(state.title).font(f(12, .bold)).lineLimit(2).minimumScaleFactor(0.7)
            countdown(28)
            Text(state.caption).font(f(10)).foregroundColor(pal.muted).lineLimit(1)
            bar
            Spacer(minLength: 0)
            if cfg.showNext, let r = state.rows.first(where: { $0.status != 1 }) {
                rowCompact(r)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var medium: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(state.title).font(f(13, .bold)).lineLimit(2).minimumScaleFactor(0.7)
                countdown(30)
                Text(state.caption).font(f(10)).foregroundColor(pal.muted).lineLimit(2)
                bar
                if cfg.showDots && !state.dots.isEmpty { dotsView.padding(.top, 2) }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !shownRows.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(shownRows) { rowCompact($0) }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 6) {
            if cfg.showGreeting {
                Text(state.greeting).font(f(12)).foregroundColor(pal.muted).lineLimit(1).minimumScaleFactor(0.7)
            }
            Text(state.title).font(f(16, .bold)).lineLimit(1).minimumScaleFactor(0.7)
            countdown(40)
            Text(state.caption).font(f(11)).foregroundColor(pal.muted).lineLimit(1)
            bar
            if cfg.showDots && !state.dots.isEmpty { dotsView.padding(.vertical, 2) }
            if cfg.showList {
                VStack(spacing: 1) {
                    ForEach(state.allRows) { rowWide($0) }
                }
            }
            Spacer(minLength: 0)
            if cfg.showWeekend || cfg.showVacation {
                HStack(spacing: 8) {
                    if cfg.showWeekend { stat("До выходных", state.weekendText) }
                    if cfg.showVacation { stat(state.vacLabel, state.vacText) }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall: small
            case .systemLarge: large
            default: medium
            }
        }
        .foregroundColor(pal.ink)
    }
}
