import Foundation

struct Lesson { let n: Int; let subject: String; let start: Date; let end: Date }
struct RowData: Identifiable { let id: Int; let tag: String; let text: String; let time: String; let current: Bool }
enum Kind { case lesson, pause, idle }
struct ScheduleState {
    let title: String
    let caption: String
    let target: Date
    let rows: [RowData]
    let kind: Kind
}

enum School {
    // номер урока: (час начала, мин начала, час конца, мин конца)
    static let bells: [Int: (Int, Int, Int, Int)] = [
        1: (8, 30, 9, 10), 2: (9, 20, 10, 0), 3: (10, 15, 10, 55), 4: (11, 10, 11, 55),
        5: (12, 5, 12, 45), 6: (12, 55, 13, 35), 7: (13, 45, 14, 25)
    ]
    // день недели Calendar: 2 = понедельник ... 6 = пятница
    static let schedule: [Int: [String]] = [
        2: ["Классный час", "Физ-ра", "История", "Иностранный язык", "Физика", "Алгебра", ""],
        3: ["Геометрия", "Химия", "Биология", "География", "Литература", "Иностранный язык", "Труд"],
        4: ["Русский язык", "Литература", "Биология", "Алгебра", "История", "Физика", "Информатика"],
        5: ["Литература", "Геометрия", "Вероятность и статистика", "Иностранный язык", "Химия", "Обществознание", "Классный час"],
        6: ["Русский язык", "Литература", "География", "Физика", "Алгебра", "Физ-ра", "ОБЗР"]
    ]
    static let holidays: Set<String> = ["2026-12-16"]
    static let vacations: [(from: String, to: String, name: String)] = [
        ("2026-12-28", "2027-01-10", "Зимние каникулы"),
        ("2027-03-22", "2027-03-28", "Весенние каникулы"),
        ("2027-05-26", "2027-08-31", "Летние каникулы")
    ]

    static var cal: Calendar { Calendar.current }

    static func key(_ d: Date) -> String {
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
    static func date(from key: String) -> Date {
        let p = key.split(separator: "-").compactMap { Int($0) }
        return cal.date(from: DateComponents(year: p[0], month: p[1], day: p[2])) ?? Date()
    }
    static func hm(_ d: Date) -> String {
        let c = cal.dateComponents([.hour, .minute], from: d)
        return String(format: "%d:%02d", c.hour ?? 0, c.minute ?? 0)
    }
    static func at(_ d: Date, _ h: Int, _ m: Int) -> Date {
        cal.date(bySettingHour: h, minute: m, second: 0, of: d) ?? d
    }
    static func vacation(on d: Date) -> (from: String, to: String, name: String)? {
        let k = key(d)
        return vacations.first { k >= $0.from && k <= $0.to }
    }

    static func lessons(on d: Date) -> [Lesson] {
        let wd = cal.component(.weekday, from: d)
        guard let subjects = schedule[wd], !holidays.contains(key(d)), vacation(on: d) == nil else { return [] }
        var res: [Lesson] = []
        for (i, s) in subjects.enumerated() where !s.isEmpty {
            let n = i + 1
            guard let b = bells[n] else { continue }
            res.append(Lesson(n: n, subject: s, start: at(d, b.0, b.1), end: at(d, b.2, b.3)))
        }
        return res
    }

    static func nextSchoolDay(after d: Date) -> Date? {
        for i in 1..<400 {
            if let x = cal.date(byAdding: .day, value: i, to: d), !lessons(on: x).isEmpty { return x }
        }
        return nil
    }

    static func row(_ l: Lesson, _ tag: String, current: Bool) -> RowData {
        RowData(id: l.n, tag: tag, text: "\(l.n). \(l.subject)", time: "\(hm(l.start))–\(hm(l.end))", current: current)
    }

    static func state(at now: Date) -> ScheduleState {
        let L = lessons(on: now)
        let cur = L.first { $0.start <= now && now < $0.end }
        let up = L.filter { $0.start > now }

        if let c = cur {
            var rows = [row(c, "Сейчас", current: true)]
            let tags = ["Дальше", "Потом"]
            for (i, l) in up.prefix(2).enumerated() { rows.append(row(l, tags[i], current: false)) }
            return ScheduleState(title: "Урок \(c.n) · \(c.subject)", caption: "до звонка в \(hm(c.end))",
                                 target: c.end, rows: rows, kind: .lesson)
        }
        if let n = up.first {
            let tags = ["Дальше", "Потом", "Затем"]
            let rows = up.prefix(3).enumerated().map { row($0.element, tags[$0.offset], current: false) }
            let title = (n.n == L.first?.n) ? "До первого урока" : "Перемена"
            return ScheduleState(title: title, caption: "до урока \(n.n) в \(hm(n.start))",
                                 target: n.start, rows: rows, kind: .pause)
        }
        let nd = nextSchoolDay(after: now)
        let first = nd.map { lessons(on: $0) } ?? []
        let tags = ["1-й", "2-й", "3-й"]
        let rows = first.prefix(3).enumerated().map { row($0.element, tags[$0.offset], current: false) }
        if let v = vacation(on: now) {
            let end = cal.date(byAdding: .day, value: 1, to: date(from: v.to)) ?? now
            return ScheduleState(title: v.name, caption: "до конца каникул", target: end, rows: rows, kind: .idle)
        }
        return ScheduleState(title: L.isEmpty ? "Сегодня без уроков" : "Уроки закончились",
                             caption: "до первого урока", target: first.first?.start ?? now, rows: rows, kind: .idle)
    }

    /// Моменты, когда виджет должен перерисоваться: начало/конец уроков и полночь.
    static func boundaries(after now: Date, days: Int) -> [Date] {
        var out = Set<Date>()
        for i in 0..<days {
            guard let d = cal.date(byAdding: .day, value: i, to: now) else { continue }
            let mid = cal.startOfDay(for: d)
            if mid > now { out.insert(mid) }
            for l in lessons(on: d) {
                if l.start > now { out.insert(l.start) }
                if l.end > now { out.insert(l.end) }
            }
        }
        return out.sorted()
    }
}
