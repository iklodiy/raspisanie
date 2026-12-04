import SwiftUI
import UIKit
import ImageIO

/// Фото для фона: сначала из общей папки (выбранное в приложении), затем файл background.jpg из проекта.
enum BackgroundImage {
    static var cached: UIImage?

    static func invalidate() { cached = nil }

    static func url() -> URL? {
        if let u = ConfigStore.groupURL()?.appendingPathComponent("background.jpg"),
           FileManager.default.fileExists(atPath: u.path) {
            return u
        }
        for ext in ["jpg", "jpeg", "png"] {
            if let u = Bundle.main.url(forResource: "background", withExtension: ext) { return u }
        }
        return nil
    }

    static func load() -> UIImage? {
        if let c = cached { return c }
        guard let u = url(), let src = CGImageSourceCreateWithURL(u as CFURL, nil) else { return nil }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 900,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else { return nil }
        let img = UIImage(cgImage: cg)
        cached = img
        return img
    }
}

struct BackgroundView: View {
    let cfg: Config

    private var pal: Palette { Themes.palette(cfg) }

    var body: some View {
        ZStack {
            pal.bg
            if cfg.bgMode == "photo", let img = BackgroundImage.load() {
                GeometryReader { g in
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: g.size.width, height: g.size.height)
                        .blur(radius: CGFloat(cfg.bgBlur))
                        .scaleEffect(1.0 + CGFloat(cfg.bgBlur) / 100)
                        .clipped()
                }
                Color.black.opacity(cfg.bgDim)
            }
        }
    }
}
