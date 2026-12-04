import SwiftUI
import UIKit

extension UIColor {
    convenience init(hex: String) {
        var s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        if s.count != 6 { s = "1F4FD8" }
        var v: UInt64 = 0
        _ = Scanner(string: s).scanHexInt64(&v)
        self.init(red: CGFloat((v >> 16) & 255) / 255,
                  green: CGFloat((v >> 8) & 255) / 255,
                  blue: CGFloat(v & 255) / 255, alpha: 1)
    }
    var hexString: String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "%02X%02X%02X", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded()))
    }
    var luminance: CGFloat {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return 0.299 * r + 0.587 * g + 0.114 * b
    }
    func mixed(white amount: CGFloat) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return UIColor(red: r + (1 - r) * amount, green: g + (1 - g) * amount, blue: b + (1 - b) * amount, alpha: 1)
    }
}

struct ThemeDef: Identifiable {
    let id: String
    let name: String
    let dark: Bool
    let bg: String
    let ink: String
    let muted: String
    let mark: String
}

struct Palette {
    let bg: Color
    let ink: Color
    let muted: Color
    let mark: Color
    let pen: Color
}

enum Themes {
    static let list: [ThemeDef] = [
        ThemeDef(id: "auto", name: "Авто", dark: false, bg: "F4F7FB", ink: "14213D", muted: "5B6B86", mark: "FFE27A"),
        ThemeDef(id: "tetrad", name: "Тетрадь", dark: false, bg: "F4F7FB", ink: "14213D", muted: "5B6B86", mark: "FFE27A"),
        ThemeDef(id: "mint", name: "Мята", dark: false, bg: "EDF7F1", ink: "12332A", muted: "4F7266", mark: "FDE68A"),
        ThemeDef(id: "sunset", name: "Закат", dark: false, bg: "FFF2E8", ink: "3A1F14", muted: "8A5E48", mark: "FFD27A"),
        ThemeDef(id: "sakura", name: "Сакура", dark: false, bg: "FFF0F5", ink: "3B1A2A", muted: "8A5A70", mark: "FFD3E3"),
        ThemeDef(id: "ocean", name: "Океан", dark: false, bg: "EAF6FA", ink: "0B2E3B", muted: "4A7585", mark: "BDF0FF"),
        ThemeDef(id: "lavender", name: "Лаванда", dark: false, bg: "F3F0FB", ink: "241A45", muted: "6B5F94", mark: "E3D8FF"),
        ThemeDef(id: "sand", name: "Песок", dark: false, bg: "F8F3E8", ink: "3A2F1A", muted: "7C6D4E", mark: "FFE9A8"),
        ThemeDef(id: "night", name: "Ночь", dark: true, bg: "0E1424", ink: "E8EEF9", muted: "93A4C3", mark: "4A3F12"),
        ThemeDef(id: "space", name: "Космос", dark: true, bg: "120B26", ink: "EDE7FF", muted: "A394D6", mark: "4B2E83"),
        ThemeDef(id: "forest", name: "Лес", dark: true, bg: "0C1A14", ink: "E4F3EA", muted: "8FB3A1", mark: "3F4A12"),
        ThemeDef(id: "graphite", name: "Графит", dark: true, bg: "151618", ink: "ECECEC", muted: "9A9CA1", mark: "4A4630"),
        ThemeDef(id: "neon", name: "Неон", dark: true, bg: "0A0A12", ink: "F2F2FF", muted: "8F90C0", mark: "2B2F6B")
    ]

    static func def(_ id: String) -> ThemeDef {
        list.first { $0.id == id } ?? list[1]
    }

    /// Палитра с учётом выбранного фона (тема, свой цвет или фото).
    static func palette(_ cfg: Config) -> Palette {
        let a = UIColor(hex: cfg.accent)
        if cfg.bgMode == "photo" {
            return Palette(bg: Color(UIColor(hex: "1B1B1F")), ink: Color.white, muted: Color.white.opacity(0.78),
                           mark: Color.white.opacity(0.22), pen: Color(a.mixed(white: 0.4)))
        }
        if cfg.bgMode == "color" {
            let bg = UIColor(hex: cfg.bgColor)
            let dark = bg.luminance < 0.5
            let ink = dark ? UIColor(hex: "F2F4F8") : UIColor(hex: "14213D")
            return Palette(bg: Color(bg), ink: Color(ink), muted: Color(ink).opacity(0.65),
                           mark: dark ? Color.white.opacity(0.18) : Color(a).opacity(0.22),
                           pen: Color(dark ? a.mixed(white: 0.4) : a))
        }
        return palette(cfg.theme, accent: cfg.accent)
    }

    static func palette(_ id: String, accent: String) -> Palette {
        let a = UIColor(hex: accent)
        if id == "auto" {
            let l = def("tetrad"), d = def("night")
            func dyn(_ lh: String, _ dh: String) -> Color {
                Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dh) : UIColor(hex: lh) })
            }
            let pen = Color(UIColor { $0.userInterfaceStyle == .dark ? a.mixed(white: 0.4) : a })
            return Palette(bg: dyn(l.bg, d.bg), ink: dyn(l.ink, d.ink), muted: dyn(l.muted, d.muted),
                           mark: dyn(l.mark, d.mark), pen: pen)
        }
        let t = def(id)
        return Palette(bg: Color(UIColor(hex: t.bg)), ink: Color(UIColor(hex: t.ink)),
                       muted: Color(UIColor(hex: t.muted)), mark: Color(UIColor(hex: t.mark)),
                       pen: Color(t.dark ? a.mixed(white: 0.4) : a))
    }
}
