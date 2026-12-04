import Foundation

/// Настройки внешнего вида. Значения по умолчанию можно менять прямо здесь.
struct Config: Codable, Equatable {
    var theme = "graphite"
    var accent = "5C5C5C"
    var font = "chalkboard"        // round, default, serif, mono, helvetica, avenir, futura, trebuchet, verdana, georgia, palatino, times, courier, menlo, typewriter, optima, arialround, marker, chalkboard, noteworthy
    var scale = 1.0           // 0.9, 1.0, 1.15
    var smartColors = false   // перемена зелёная, конец урока оранжевый
    var showNext = true
    var showList = true
    var showDots = true
    var showGreeting = true
    var showWeekend = true
    var showVacation = true
    var showProgress = true
    var emoji = true
}

enum ConfigStore {
    static let fileName = "config.json"
    static let defaultsKey = "config"

    /// Общая папка приложения и виджета (App Group). Может быть недоступна при установке с бесплатным Apple ID.
    static func groupURL() -> URL? {
        let fm = FileManager.default
        var ids: [String] = []
        if let bid = Bundle.main.bundleIdentifier {
            var app = bid
            if app.hasSuffix(".widget") { app = String(app.dropLast(".widget".count)) }
            ids.append("group." + app)
        }
        ids.append("group.kz.schoolwidget.app")
        for id in ids {
            if let u = fm.containerURL(forSecurityApplicationGroupIdentifier: id) { return u }
        }
        return nil
    }

    static var isShared: Bool { groupURL() != nil }

    static func load() -> Config {
        if let u = groupURL()?.appendingPathComponent(fileName),
           let d = try? Data(contentsOf: u),
           let c = try? JSONDecoder().decode(Config.self, from: d) {
            return c
        }
        if let d = UserDefaults.standard.data(forKey: defaultsKey),
           let c = try? JSONDecoder().decode(Config.self, from: d) {
            return c
        }
        return Config()
    }

    @discardableResult
    static func save(_ c: Config) -> Bool {
        guard let d = try? JSONEncoder().encode(c) else { return false }
        UserDefaults.standard.set(d, forKey: defaultsKey)
        guard let u = groupURL()?.appendingPathComponent(fileName) else { return false }
        do { try d.write(to: u, options: .atomic); return true } catch { return false }
    }
}
