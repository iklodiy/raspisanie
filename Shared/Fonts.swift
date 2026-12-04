import SwiftUI
import UIKit

struct FontDef: Identifiable {
    let id: String
    let name: String
    let regular: String?   // PostScript-имя обычного начертания (nil = системный шрифт)
    let bold: String?
    let design: Font.Design
}

enum Fonts {
    static let list: [FontDef] = [
        FontDef(id: "round", name: "Округлый", regular: nil, bold: nil, design: .rounded),
        FontDef(id: "default", name: "Стандарт", regular: nil, bold: nil, design: .default),
        FontDef(id: "serif", name: "Классика", regular: nil, bold: nil, design: .serif),
        FontDef(id: "mono", name: "Моно", regular: nil, bold: nil, design: .monospaced),
        FontDef(id: "helvetica", name: "Helvetica Neue", regular: "HelveticaNeue", bold: "HelveticaNeue-Bold", design: .default),
        FontDef(id: "avenir", name: "Avenir Next", regular: "AvenirNext-Regular", bold: "AvenirNext-Bold", design: .default),
        FontDef(id: "futura", name: "Futura", regular: "Futura-Medium", bold: "Futura-Bold", design: .default),
        FontDef(id: "trebuchet", name: "Trebuchet", regular: "TrebuchetMS", bold: "TrebuchetMS-Bold", design: .default),
        FontDef(id: "verdana", name: "Verdana", regular: "Verdana", bold: "Verdana-Bold", design: .default),
        FontDef(id: "georgia", name: "Georgia", regular: "Georgia", bold: "Georgia-Bold", design: .default),
        FontDef(id: "palatino", name: "Palatino", regular: "Palatino-Roman", bold: "Palatino-Bold", design: .default),
        FontDef(id: "times", name: "Times", regular: "TimesNewRomanPSMT", bold: "TimesNewRomanPS-BoldMT", design: .default),
        FontDef(id: "courier", name: "Courier", regular: "CourierNewPSMT", bold: "CourierNewPS-BoldMT", design: .default),
        FontDef(id: "menlo", name: "Menlo", regular: "Menlo-Regular", bold: "Menlo-Bold", design: .default),
        FontDef(id: "typewriter", name: "Typewriter", regular: "AmericanTypewriter", bold: "AmericanTypewriter-Bold", design: .default),
        FontDef(id: "optima", name: "Optima", regular: "Optima-Regular", bold: "Optima-Bold", design: .default),
        FontDef(id: "arialround", name: "Arial Rounded", regular: "ArialRoundedMTBold", bold: "ArialRoundedMTBold", design: .default),
        FontDef(id: "marker", name: "Marker Felt", regular: "MarkerFelt-Thin", bold: "MarkerFelt-Wide", design: .default),
        FontDef(id: "chalkboard", name: "Chalkboard", regular: "ChalkboardSE-Regular", bold: "ChalkboardSE-Bold", design: .default),
        FontDef(id: "noteworthy", name: "Noteworthy", regular: "Noteworthy-Light", bold: "Noteworthy-Bold", design: .default),
        // Шрифты, которые добавляются файлами .ttf в папку Shared (если файла нет, шрифт не показывается)
        FontDef(id: "nunito", name: "Nunito", regular: "Nunito-Regular", bold: "Nunito-Bold", design: .default),
        FontDef(id: "quicksand", name: "Quicksand", regular: "Quicksand-Regular", bold: "Quicksand-Bold", design: .default),
        FontDef(id: "comfortaa", name: "Comfortaa", regular: "Comfortaa-Regular", bold: "Comfortaa-Bold", design: .default),
        FontDef(id: "montserrat", name: "Montserrat", regular: "Montserrat-Regular", bold: "Montserrat-Bold", design: .default),
        FontDef(id: "rubik", name: "Rubik", regular: "Rubik-Regular", bold: "Rubik-Bold", design: .default),
        FontDef(id: "manrope", name: "Manrope", regular: "Manrope-Regular", bold: "Manrope-Bold", design: .default),
        FontDef(id: "raleway", name: "Raleway", regular: "Raleway-Regular", bold: "Raleway-Bold", design: .default),
        FontDef(id: "ptsans", name: "PT Sans", regular: "PTSans-Regular", bold: "PTSans-Bold", design: .default)
    ]

    /// Только те шрифты, которые реально есть на устройстве.
    static var available: [FontDef] {
        list.filter { d in
            guard let r = d.regular else { return true }
            return UIFont(name: r, size: 12) != nil
        }
    }

    static func def(_ id: String) -> FontDef {
        list.first { $0.id == id } ?? list[0]
    }

    static func font(_ id: String, size: CGFloat, weight: Font.Weight) -> Font {
        let d = def(id)
        guard let r = d.regular else {
            return .system(size: size, weight: weight, design: d.design)
        }
        let heavy = weight == .bold || weight == .semibold || weight == .heavy || weight == .black
        return .custom(heavy ? (d.bold ?? r) : r, size: size)
    }
}
