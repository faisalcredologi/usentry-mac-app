import CoreText
import SwiftUI

/// uSentry brand: the palette from the identity board, the typefaces, and the shield mark.
enum Brand {
    // Palette
    static let navy = Color(red: 10 / 255, green: 17 / 255, blue: 40 / 255)  // #0A1128
    static let slate = Color(red: 27 / 255, green: 38 / 255, blue: 59 / 255)  // #1B263B
    static let teal = Color(red: 0, green: 229 / 255, blue: 181 / 255)  // #00E5B5
    static let blue = Color(red: 0, green: 180 / 255, blue: 216 / 255)  // #00B4D8
    static let coral = Color(red: 1, green: 107 / 255, blue: 53 / 255)  // #FF6B35
    static let ice = Color(red: 248 / 255, green: 250 / 255, blue: 252 / 255)  // #F8FAFC

    /// The default accent, as stored by the accent setting.
    static let accentHex = "00E5B5"

    private(set) static var fontsRegistered = false

    /// Registers the bundled typefaces (Inter and Space Grotesk, both OFL) once per launch.
    static func registerFonts() {
        guard !fontsRegistered,
            let dir = Bundle.main.resourceURL?.appendingPathComponent("Fonts", isDirectory: true),
            let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
        else { return }
        for file in files where file.pathExtension.lowercased() == "ttf" {
            CTFontManagerRegisterFontsForURL(file as CFURL, .process, nil)
        }
        fontsRegistered = true
    }

    /// UI text: Inter, falling back to the system font when it is not bundled (tests, `swift run`).
    static func text(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        fontsRegistered ? Font.custom("Inter", size: size).weight(weight) : .system(size: size, weight: weight)
    }
    /// Display text (the wordmark, big numbers): Space Grotesk.
    static func display(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        fontsRegistered ? Font.custom("Space Grotesk", size: size).weight(weight) : .system(size: size, weight: weight)
    }
}

/// The shield mark, rendered once from the same geometry as the app icon.
struct SentryMark: View {
    var glow = false
    var body: some View {
        Image(decorative: Self.rendered(glow: glow), scale: 2)
            .resizable()
            .scaledToFit()
            .accessibilityHidden(true)
    }

    nonisolated(unsafe) private static var cache: [Bool: CGImage] = [:]

    private static func rendered(glow: Bool) -> CGImage {
        if let cached = cache[glow] { return cached }
        let side = 512
        let ctx = CGContext(
            data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        // Top-left origin, like the icon generator.
        ctx.translateBy(x: 0, y: CGFloat(side))
        ctx.scaleBy(x: 1, y: -1)
        SentryGeometry.drawMark(
            in: ctx, rect: CGRect(x: 0, y: 0, width: side, height: side), glow: glow)
        let image = ctx.makeImage()!
        cache[glow] = image
        return image
    }
}

/// The wordmark: a teal "u" and an ice-white "Sentry".
struct Wordmark: View {
    var size: CGFloat = 28
    var body: some View {
        HStack(spacing: 0) {
            Text("u").foregroundStyle(Brand.teal)
            Text("Sentry").foregroundStyle(Brand.ice)
        }
        .font(Brand.display(size, .bold))
        .tracking(-0.5)
        .lineLimit(1)
        .accessibilityLabel("uSentry")
    }
}
