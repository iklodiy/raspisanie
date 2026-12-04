import Foundation

struct Lesson { let n: Int; let subject: String; let start: Date; let end: Date }

/// status: 0 прошёл, 1 идёт, 2 впереди
struct RowData: Identifiable {
    let id: Int
    let tag: String
    let subject: String
    let time: String
    let status: Int
    let emoji: String
    var text: String { "\(id). \(subject)" }
}

enum Kind { case lesson, pause, idle }

struct ScheduleState {
    var title = ""
    var caption = ""
    var target = Date()
    var kind = Kind.idle
    var rows: [RowData] = []
    var allRows: [RowData] = []
    var dots: [Int] = []          // 0 прошёл, 1 идёт, 2 впереди
    var progress: ClosedRange<Date>? = nil
    var warn = false
    var greeting = ""
    var weekendText = ""
    var vacLabel = ""
    var vacText = ""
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
    static func dhm(_ s: TimeInterval) -> String {
        if s <= 0 { return "0 мин" }
        let t = Int(s)
        let d = t / 86400, h = (t % 86400) / 3600, m = (t % 3600) / 60
        return (d > 0 ? "\(d) д " : "") + ((d > 0 || h > 0) ? "\(h) ч " : "") + "\(m) мин"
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

    static func emoji(_ subject: String) -> String {
        let s = subject.lowercased()
        let map: [(String, String)] = [
            ("физ-ра", "🏃"), ("физик", "⚛️"), ("хими", "🧪"), ("биолог", "🧬"), ("географ", "🌍"),
            ("истори", "🏛️"), ("литератур", "📖"), ("русск", "✏️"), ("иностран", "🗣️"), ("алгебр", "➗"),
            ("геометр", "📐"), ("информат", "💻"), ("обществ", "👥"), ("вероятност", "🎲"),
            ("труд", "🔧"), ("обзр", "🛡️"), ("классный", "🏫")
        ]
        for (k, v) in map where s.contains(k) { return v }
        return ""
    }

    static func row(_ l: Lesson, _ tag: String, _ status: Int) -> RowData {
        RowData(id: l.n, tag: tag, subject: l.subject, time: "\(hm(l.start))–\(hm(l.end))",
                status: status, emoji: emoji(l.subject))
    }

    static func status(_ l: Lesson, _ now: Date) -> Int {
        l.end <= now ? 0 : (l.start <= now ? 1 : 2)
    }

    static func state(at now: Date) -> ScheduleState {
        var s = ScheduleState()
        let L = lessons(on: now)
        let wd = cal.component(.weekday, from: now)
        let cur = L.first { $0.start <= now && now < $0.end }
        let up = L.filter { $0.start > now }
        let rem = up.count + (cur == nil ? 0 : 1)

        // приветствие
        let h = cal.component(.hour, from: now)
        let hello = h < 5 ? "Доброй ночи" : (h < 12 ? "Доброе утро" : (h < 18 ? "Добрый день" : "Добрый вечер"))
        var extra = ""
        if vacation(on: now) != nil { extra = "отдыхаем" }
        else if wd == 6 { extra = "пятница, финишная прямая" }
        else if wd == 2 && rem > 0 { extra = "новая неделя, поехали" }
        else if rem > 0 { extra = "осталось уроков: \(rem)" }
        s.greeting = extra.isEmpty ? hello : hello + ", " + extra

        // до выходных
        s.weekendText = "Выходные идут"
        if vacation(on: now) != nil {
            s.weekendText = "Каникулы идут"
        } else if wd != 1 && wd != 7 {
            if let day = cal.date(byAdding: .day, value: 6 - wd, to: now) {
                let t = at(day, 14, 25)
                if t > now { s.weekendText = dhm(t.timeIntervalSince(now)) }
            }
        }

        // до каникул
        s.vacLabel = "До каникул"
        s.vacText = "—"
        if let v = vacation(on: now) {
            let end = cal.date(byAdding: .day, value: 1, to: date(from: v.to)) ?? now
            s.vacLabel = v.name
            s.vacText = "ещё " + dhm(end.timeIntervalSince(now))
        } else if let nx = vacations.first(where: { date(from: $0.from) > now }) {
            let word = nx.name.split(separator: " ").first.map { String($0).lowercased() } ?? ""
            s.vacLabel = "До каникул · " + word
            s.vacText = dhm(date(from: nx.from).timeIntervalSince(now))
        }

        if !L.isEmpty { s.dots = L.map { $0.end <= now ? 0 : ($0.start <= now ? 1 : 2) } }

        if let c = cur {
            s.kind = .lesson
            s.title = "Урок \(c.n) · \(c.subject)"
            s.caption = "до звонка в \(hm(c.end))"
            s.target = c.end
            s.progress = c.start...c.end
            s.warn = c.end.timeIntervalSince(now) <= 300
            var rows = [row(c, "Сейчас", 1)]
            let tags = ["Дальше", "Потом"]
            for (i, l) in up.prefix(2).enumerated() { rows.append(row(l, tags[i], 2)) }
            s.rows = rows
            s.allRows = L.map { row($0, "", status($0, now)) }
            return s
        }

        if let n = up.first {
            s.kind = .pause
            s.title = (n.n == L.first?.n) ? "До первого урока" : "Перемена"
            s.caption = "до урока \(n.n) в \(hm(n.start))"
            s.target = n.start
            let from = L.last(where: { $0.end <= now })?.end ?? n.start.addingTimeInterval(-3600)
            s.progress = from...n.start
            let tags = ["Дальше", "Потом", "Затем"]
            s.rows = up.prefix(3).enumerated().map { row($0.element, tags[$0.offset], 2) }
            s.allRows = L.map { row($0, "", status($0, now)) }
            return s
        }

        // уроки закончились / выходной / каникулы
        s.kind = .idle
        let nd = nextSchoolDay(after: now)
        let first = nd.map { lessons(on: $0) } ?? []
        let tags = ["1-й", "2-й", "3-й"]
        s.rows = first.prefix(3).enumerated().map { row($0.element, tags[$0.offset], 2) }
        s.allRows = first.map { row($0, "", 2) }
        s.target = first.first?.start ?? now
        s.caption = "до первого урока"
        if let v = vacation(on: now) {
            s.title = v.name
            s.target = cal.date(byAdding: .day, value: 1, to: date(from: v.to)) ?? now
            s.caption = "до конца каникул"
        } else {
            s.title = L.isEmpty ? "Сегодня без уроков" : "Уроки закончились"
        }
        return s
    }

    /// Моменты, когда виджет должен перерисоваться.
    static func boundaries(after now: Date, days: Int) -> [Date] {
        var out = Set<Date>()
        for i in 0..<days {
            guard let d = cal.date(byAdding: .day, value: i, to: now) else { continue }
            let mid = cal.startOfDay(for: d)
            if mid > now { out.insert(mid) }
            for l in lessons(on: d) {
                if l.start > now { out.insert(l.start) }
                if l.end > now { out.insert(l.end) }
                let warn = l.end.addingTimeInterval(-300)
                if warn > now { out.insert(warn) }
            }
        }
        return out.sorted()
    }
}
