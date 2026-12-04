import Foundation

/// Настройки внешнего вида. Значения по умолчанию можно менять прямо здесь.
struct Config: Codable, Equatable {
    var theme = "graphite"
    var accent = "5C5C5C"
    var font = "nunito"        // round, default, serif, mono, helvetica, avenir, futura, trebuchet, verdana, georgia, palatino, times, courier, menlo, typewriter, optima, arialround, marker, chalkboard, noteworthy, nunito, quicksand, comfortaa, montserrat, rubik, manrope, raleway, ptsans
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
    var bgMode = "color"      // theme, color, photo
    var bgColor = "000000"
    var bgDim = 0.3           // затемнение фото, 0...0.8
    var bgBlur = 0.0          // размытие фото, 0...20

    enum CodingKeys: String, CodingKey {
        case theme, accent, font, scale, smartColors, showNext, showList, showDots, showGreeting
        case showWeekend, showVacation, showProgress, emoji, bgMode, bgColor, bgDim, bgBlur
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        theme = try c.decodeIfPresent(String.self, forKey: .theme) ?? theme
        accent = try c.decodeIfPresent(String.self, forKey: .accent) ?? accent
        font = try c.decodeIfPresent(String.self, forKey: .font) ?? font
        scale = try c.decodeIfPresent(Double.self, forKey: .scale) ?? scale
        smartColors = try c.decodeIfPresent(Bool.self, forKey: .smartColors) ?? smartColors
        showNext = try c.decodeIfPresent(Bool.self, forKey: .showNext) ?? showNext
        showList = try c.decodeIfPresent(Bool.self, forKey: .showList) ?? showList
        showDots = try c.decodeIfPresent(Bool.self, forKey: .showDots) ?? showDots
        showGreeting = try c.decodeIfPresent(Bool.self, forKey: .showGreeting) ?? showGreeting
        showWeekend = try c.decodeIfPresent(Bool.self, forKey: .showWeekend) ?? showWeekend
        showVacation = try c.decodeIfPresent(Bool.self, forKey: .showVacation) ?? showVacation
        showProgress = try c.decodeIfPresent(Bool.self, forKey: .showProgress) ?? showProgress
        emoji = try c.decodeIfPresent(Bool.self, forKey: .emoji) ?? emoji
        bgMode = try c.decodeIfPresent(String.self, forKey: .bgMode) ?? bgMode
        bgColor = try c.decodeIfPresent(String.self, forKey: .bgColor) ?? bgColor
        bgDim = try c.decodeIfPresent(Double.self, forKey: .bgDim) ?? bgDim
        bgBlur = try c.decodeIfPresent(Double.self, forKey: .bgBlur) ?? bgBlur
    }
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
