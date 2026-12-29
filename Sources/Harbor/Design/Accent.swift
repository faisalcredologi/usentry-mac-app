import SwiftUI

/// The user's accent color. One picked color becomes three shades, each adjusted
/// just enough to stay readable: on light pages, on dark pages, and under white text.
struct Accent: Equatable {
    static let key = "harborAccent"
    static let standard = "00E5B5"
    static let presets: [(name: String, hex: String)] = [
        ("Aqua", standard), ("Coral", "FF6B35"), ("Signal", "00B4D8"), ("Silver", "A8A8AE"),
        ("Blue", "4DA3FF"), ("Indigo", "8B8CFF"), ("Purple", "C084FC"),
        ("Pink", "FF7AB6"), ("Red", "FF6B6B"), ("Orange", "FF9F43"), ("Green", "5BD68A"),
    ]
    struct RGB: Equatable {
        var r, g, b: Double
        init(_ r: Double, _ g: Double, _ b: Double) { (self.r, self.g, self.b) = (r, g, b) }
        init?(hex: String) {
            guard hex.count == 6, let v = Int(hex, radix: 16) else { return nil }
            self.init(Double(v >> 16 & 255) / 255, Double(v >> 8 & 255) / 255, Double(v & 255) / 255)
        }
        var hex: String {
            String(format: "%02X%02X%02X", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded()))
        }
        var luminance: Double {
            func linear(_ c: Double) -> Double { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
            return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
        }
        func contrast(_ other: RGB) -> Double {
            (max(luminance, other.luminance) + 0.05) / (min(luminance, other.luminance) + 0.05)
        }
        /// Moves toward black or white in small steps until it reads against `ground`.
        func readable(on ground: RGB, toward target: Double) -> RGB {
            var color = self
            for _ in 0..<60 where color.contrast(ground) < 4.6 {
                color = RGB(
                    color.r + (target - color.r) * 0.05, color.g + (target - color.g) * 0.05,
                    color.b + (target - color.b) * 0.05)
            }
            return color
        }
        func tone(_ alpha: Double = 1) -> PlatformColor { .rgb(r, g, b, alpha) }
    }
    let light, dark, fill: RGB
    let nearPurple, gray: Bool
    init(hex: String) {
        let base = RGB(hex: hex) ?? RGB(hex: Self.standard)!
        light = base.readable(on: RGB(0.93, 0.95, 0.97), toward: 0)
        dark = base.readable(on: RGB(0.16, 0.16, 0.17), toward: 1)
        fill = base.readable(on: RGB(1, 1, 1), toward: 0)
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        base.tone().getHue(&hue, saturation: &saturation, brightness: nil, alpha: nil)
        gray = saturation < 0.12
        nearPurple = saturation > 0.15 && abs(hue - 0.69) < 0.13
    }
    static func hex(_ color: Color) -> String? {
        #if os(macOS)
            guard let c = NSColor(color).usingColorSpace(.sRGB) else { return nil }
        #else
            let c = UIColor(color)
        #endif
        var (r, g, b): (CGFloat, CGFloat, CGFloat) = (0, 0, 0)
        c.getRed(&r, green: &g, blue: &b, alpha: nil)
        func clamp(_ v: CGFloat) -> Double { min(1, max(0, Double(v))) }
        return RGB(clamp(r), clamp(g), clamp(b)).hex
    }
}

/// The colors of the chosen theme and accent. Views that use one are redrawn when it changes, and only then.
/// Each color is made once: a new dynamic color never equals the last one, so making them on the fly
/// would redraw everything that uses them.
@Observable final class Look: @unchecked Sendable {
    static let shared = Look()
    struct Colors {
        let page, tile, soft, hair, accent, fill, button, upload: Color
        private let light: Accent.RGB
        private let washes: [Int: Color]
        init(hex: String, oled: Bool) {
            page = .dual(0xF3F6FA, oled ? 0x000000 : 0x0A1128)
            tile = .dual(0xFFFFFF, oled ? 0x000000 : 0x1B263B)
            soft = .dual(0xE9EEF4, oled ? 0x19191B : 0x27344D)
            hair = .dual(0xD5DCE5, oled ? 0x232326 : 0x35455F)
            let a = Accent(hex: hex)
            light = a.light
            accent = .adaptive(a.light.tone(), a.dark.tone())
            fill = Color(platform: a.fill.tone())
            // A gray accent would make the brightest thing on a black page a gray slab.
            button = oled && a.gray ? Color(white: 0.21) : fill
            upload = a.nearPurple ? .amber : .iris
            washes = Dictionary(uniqueKeysWithValues: [0, 7, 16, 18, 20].map { ($0, Self.wash(a.light, $0)) })
        }
        private static func wash(_ light: Accent.RGB, _ percent: Int) -> Color {
            .adaptive(light.tone(Double(percent) / 100), PlatformColor(white: 1, alpha: Double(percent) / 100 * 0.8))
        }
        func pick(_ strength: Double) -> Color {
            let percent = Int((strength * 100).rounded())
            return washes[percent] ?? Self.wash(light, percent)
        }
    }
    private(set) var colors: Colors
    @ObservationIgnored private var hex: String
    @ObservationIgnored private var oled: Bool
    private static func stored() -> (String, Bool) {
        (
            UserDefaults.standard.string(forKey: Accent.key) ?? Accent.standard,
            (UserDefaults.standard.string(forKey: Theme.key) ?? Theme.standard) == Theme.oled.rawValue
        )
    }
    private init() {
        (hex, oled) = Self.stored()
        colors = Colors(hex: hex, oled: oled)
    }
    /// Reads the settings again after one of them changed.
    func sync() {
        let new = Self.stored()
        guard new != (hex, oled) else { return }
        (hex, oled) = new
        colors = Colors(hex: hex, oled: oled)
    }
}

extension Color {
    /// Accent for text, icons and lines.
    static var accent: Color { Look.shared.colors.accent }
    /// Accent behind white text.
    static var accentFill: Color { Look.shared.colors.fill }
    /// The main button in the OLED theme.
    static var accentButton: Color { Look.shared.colors.button }
    /// Selection and hover: accent wash on light, plain gray on the noir dark theme.
    static func pick(_ strength: Double) -> Color { Look.shared.colors.pick(strength) }
    /// The second chart color, kept apart from the accent.
    static var upload: Color { Look.shared.colors.upload }
}

struct AccentPicker: View {
    @AppStorage(Accent.key) private var hex = Accent.standard
    @Environment(\.narrow) private var narrow
    var custom: Bool { !Accent.presets.contains { $0.hex == hex } }
    var body: some View {
        if narrow {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                presets
                picker
            }
        } else {
            HStack(spacing: Touch.size(4, 2)) {
                presets
                Divider().frame(height: 20)
                picker
            }
        }
    }
    var presets: some View {
        ForEach(Accent.presets, id: \.hex) { preset in
            Button { hex = preset.hex } label: {
                Circle().fill(Color(platform: Accent.RGB(hex: preset.hex)!.tone()).gradient)
                    .frame(width: Touch.size(20, 28), height: Touch.size(20, 28)).padding(Touch.size(3, 4))
                    .overlay { if hex == preset.hex { Circle().strokeBorder(Color.ink, lineWidth: 2) } }
                    .frame(minHeight: narrow ? 44 : nil).contentShape(Rectangle())
            }.buttonStyle(.plain).help(preset.name).accessibilityLabel(preset.name)
                .accessibilityAddTraits(hex == preset.hex ? .isSelected : [])
        }
    }
    var picker: some View {
        ColorPicker(
            "Custom accent color",
            selection: Binding(
                get: { Color(platform: (Accent.RGB(hex: hex) ?? Accent.RGB(hex: Accent.standard)!).tone()) },
                set: { if let value = Accent.hex($0) { hex = value } }), supportsOpacity: false
        ).labelsHidden().help("Pick any color").padding(3)
            .overlay {
                if custom {
                    RoundedRectangle(cornerRadius: Touch.size(9, 20)).strokeBorder(Color.ink, lineWidth: 2)
                }
            }
    }
}
