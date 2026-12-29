import SwiftUI

/// Appearance choices. OLED is the dark theme with every surface at true black.
enum Theme: String, CaseIterable {
    case system = "System", light = "Light", dark = "Dark", oled = "OLED"
    static let key = "harborStyle"
    static let standard = Theme.dark.rawValue
    static func scheme(_ stored: String) -> ColorScheme? {
        switch Theme(rawValue: stored) {
        case .light: .light
        case .dark, .oled: .dark
        default: nil
        }
    }
}
/// Covers the system's gray sidebar and inspector material with black in the OLED theme.
struct OLEDBackdrop: ViewModifier {
    @AppStorage(Theme.key) private var style = Theme.standard
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        let on = style == Theme.oled.rawValue && scheme == .dark
        content.scrollContentBackground(on ? .hidden : .automatic)
            .background { if on { Color.black.ignoresSafeArea() } }
    }
}
extension Color {
    static func dual(_ light: Int, _ dark: Int) -> Color {
        func shade(_ v: Int) -> PlatformColor {
            .rgb(Double((v >> 16) & 255) / 255, Double((v >> 8) & 255) / 255, Double(v & 255) / 255)
        }
        return adaptive(shade(light), shade(dark))
    }
    static let iris = dual(0x6256CC, 0xA99AFF)
    static let ice = dual(0x0E7490, 0x00B4D8)
    static let lime = dual(0x168253, 0x62DCA7)
    static let coral = dual(0xC2410C, 0xFF6B35)
    static let amber = dual(0xA25B07, 0xFFBE64)
    static var page: Color { Look.shared.colors.page }
    static var tile: Color { Look.shared.colors.tile }
    static var soft: Color { Look.shared.colors.soft }
    static var hair: Color { Look.shared.colors.hair }
    static let dim = dual(0x606B7C, 0xA3A3A8)
    #if os(macOS)
        static let ink = dual(0x182235, 0xF8FAFC)
    #else
        /// The system's own text color, so page titles, rows and cards all match.
        static let ink = Color(uiColor: .label)
    #endif
}
extension View {
    /// Content surface. Real glass is kept for controls and floating elements,
    /// so tables and forms stay legible and cheap to scroll.
    func panel(_ inset: CGFloat = 18, radius: CGFloat = 20) -> some View {
        modifier(PanelSurface(inset: inset, radius: radius))
    }
    /// The backdrop behind every sheet.
    func sheetSurface(edge: Bool = false) -> some View { modifier(SheetSurface(edge: edge)) }
    func oledBackdrop() -> some View { modifier(OLEDBackdrop()) }
    func eyebrow() -> some View {
        font(.ui(10.5, .semibold)).tracking(0.7).textCase(.uppercase).foregroundStyle(Color.dim)
    }
    func titleFont(_ size: CGFloat = 17) -> some View {
        // One size for every card title on iPhone and iPad.
        let size = Touch.on && size < 18 ? 17 : size
        return font(.ui(size, .semibold)).tracking(-0.35).foregroundStyle(Color.ink)
    }
    func smallText() -> some View { font(.ui(12)).foregroundStyle(Color.dim) }
    func inputStyle() -> some View {
        textFieldStyle(.plain).padding(.horizontal, Touch.size(10, 13)).frame(minHeight: Touch.size(34, 44))
            .fieldSurface(Color.soft.opacity(0.75))
    }
}
extension View {
    /// The box around every text field, menu and choice in a form.
    func fieldSurface(_ fill: Color = .soft) -> some View {
        let shape = RoundedRectangle(cornerRadius: Touch.size(10, 12), style: .continuous)
        return background(fill, in: shape).overlay(shape.strokeBorder(Color.hair.opacity(0.8)))
    }
}
struct SheetSurface: ViewModifier {
    /// A full-height phone sheet needs no outline. Windows and half-height sheets do.
    var edge: Bool
    @Environment(\.handset) private var handset
    @AppStorage(Theme.key) private var style = Theme.standard
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        content.background { Ambient(tone: .accent, strength: 0.6).ignoresSafeArea() }
            .overlay {
                // Black on black needs an edge.
                if (edge || !handset) && style == Theme.oled.rawValue && scheme == .dark {
                    ConcentricRectangle(corners: .concentric(minimum: 16), isUniform: true)
                        .stroke(Color.white.opacity(0.09), lineWidth: 1).ignoresSafeArea().allowsHitTesting(false)
                }
            }
    }
}
struct PanelSurface: ViewModifier {
    @AppStorage(Theme.key) private var style = Theme.standard
    @Environment(\.colorScheme) private var scheme
    var inset: CGFloat
    var radius: CGFloat
    func body(content: Content) -> some View {
        // iPhone and iPad cards share one corner and one margin.
        let shape = RoundedRectangle(cornerRadius: Touch.size(radius, Touch.card), style: .continuous)
        let dark = scheme == .dark
        let oled = dark && style == Theme.oled.rawValue
        content.padding(inset == 0 ? 0 : Touch.size(inset, Touch.inset))
            // The shadow belongs to the shape alone. On the whole card it would be drawn again for every changed number.
            .background {
                shape.fill(oled ? OLED.card : dark ? Brand.slate.opacity(0.6) : Color.white.opacity(0.78))
                    .shadow(color: .black.opacity(dark ? 0 : 0.05), radius: dark ? 0 : 12, y: dark ? 0 : 5)
            }
            .overlay(
                shape.strokeBorder(
                    LinearGradient(
                        colors: oled
                            ? [OLED.edge, OLED.edge] : dark
                            ? [.white.opacity(0.17), .white.opacity(0.05)] : [.white, Color.hair.opacity(0.7)],
                        startPoint: .top, endPoint: .bottom), lineWidth: 1)
            )
    }
}
/// Surfaces on true black. A shade of gray separates them, not a bright outline.
enum OLED {
    static let card = Color(white: 0.062)
    static let control = Color(white: 0.125)
    static let edge = Color.white.opacity(0.045)
}
/// Glass, except in the OLED theme. There its bright rim would outline every control against black,
/// so the same shape is filled with a quiet gray.
struct Glazed<S: InsettableShape>: ViewModifier {
    @AppStorage(Theme.key) private var style = Theme.standard
    @Environment(\.colorScheme) private var scheme
    let glass: Glass
    let shape: S
    var fill = OLED.card
    func body(content: Content) -> some View {
        if style == Theme.oled.rawValue && scheme == .dark {
            content.background(fill, in: shape).overlay(shape.strokeBorder(OLED.edge).allowsHitTesting(false))
        } else {
            content.glassEffect(glass, in: shape)
        }
    }
}
extension View {
    func glazed<S: InsettableShape>(_ glass: Glass = .regular, in shape: S, fill: Color = OLED.card) -> some View {
        modifier(Glazed(glass: glass, shape: shape, fill: fill))
    }
    /// For menus that are a circle on a phone and a labelled button elsewhere.
    func menuGlass(round: Bool) -> some View { menuStyle(.button).buttonStyle(MenuGlass(round: round)) }
    /// In the front window the Mac fills a glass button with the tint around it, which makes every
    /// secondary button as loud as the main one. Without a tint it stays clear glass.
    @ViewBuilder func clearGlass() -> some View {
        #if os(macOS)
            tint(nil)
        #else
            self
        #endif
    }
    func roundGlass() -> some View { buttonStyle(RoundGlass()) }
}
/// The gray button used in place of glass on true black.
private struct OLEDButton: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    @Environment(\.controlSize) private var size
    @Environment(\.buttonSizing) private var sizing
    var fill = OLED.control
    var text: Color? = nil
    var circle = false
    func makeBody(configuration: Configuration) -> some View {
        let large = size == .large
        let height: CGFloat = Touch.on ? (large ? (circle ? 44 : 50) : 36) : (large ? 30 : 24)
        configuration.label.lineLimit(1).foregroundStyle(text ?? (configuration.role == .destructive ? Color.coral : Color.accent))
            .opacity(enabled ? 1 : 0.4)
            .padding(.horizontal, circle ? 0 : Touch.size(14, large ? 20 : 14))
            .frame(maxWidth: sizing == .flexible ? .infinity : nil).frame(width: circle ? height : nil)
            .frame(minHeight: height).background(enabled ? fill : fill.mix(with: .black, by: 0.6), in: Capsule())
            .brightness(configuration.isPressed ? 0.07 : 0).contentShape(Capsule())
    }
}
/// Menus only accept a plain button style, so they get their own.
struct MenuGlass: ButtonStyle {
    let round: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.fontWeight(.medium).foregroundStyle(round ? Color.ink : Color.accent).lineLimit(1)
            .padding(.horizontal, round ? 0 : 16).frame(width: round ? Touch.size(30, 44) : nil).frame(height: Touch.size(30, 44))
            .contentShape(Capsule()).glazed(.regular.interactive(), in: Capsule(), fill: OLED.control)
    }
}
struct RoundGlass: PrimitiveButtonStyle {
    @Environment(\.controlSize) private var size
    @AppStorage(Theme.key) private var style = Theme.standard
    @Environment(\.colorScheme) private var scheme
    func makeBody(configuration: Configuration) -> some View {
        if style == Theme.oled.rawValue && scheme == .dark {
            Button(configuration).buttonStyle(OLEDButton(text: .ink, circle: true)).controlSize(Touch.on ? .large : size)
        } else {
            Button(configuration).buttonStyle(.glass).buttonBorderShape(.circle).controlSize(Touch.on ? .large : size).clearGlass()
        }
    }
}
/// A soft wash behind the content that gives glass something to refract.
/// Light mode takes its tint from the state of the network. Dark mode is strictly black and gray.
struct Ambient: View {
    @AppStorage(Theme.key) private var style = Theme.standard
    @Environment(\.colorScheme) private var scheme
    var tone: Color = .accent
    var strength = 1.0
    var body: some View {
        let dark = scheme == .dark
        let level = (dark ? 0.12 : 0.19) * strength
        ZStack {
            Color.page
            if !(dark && style == Theme.oled.rawValue) { GeometryReader { area in
                let w = area.size.width
                let h = area.size.height
                ZStack {
                    glow((dark ? Brand.teal : tone).opacity(level), w * 0.62).position(x: w * 0.12, y: 0)
                    glow((dark ? Brand.blue : Color.iris).opacity(level * 0.85), w * 0.55).position(x: w * 0.95, y: h * 0.12)
                    glow((dark ? Color.white : Color.ice).opacity(level * (dark ? 0.4 : 0.7)), w * 0.6).position(x: w * 0.6, y: h * 1.05)
                }
            } }
        }.accessibilityHidden(true)
    }
    private func glow(_ color: Color, _ radius: CGFloat) -> some View {
        Rectangle().fill(RadialGradient(colors: [color, color.opacity(0)], center: .center, startRadius: 0, endRadius: max(1, radius)))
            .frame(width: radius * 2, height: radius * 2)
    }
}
struct Badge: View {
    let title: String
    var tone: Color = .accent
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 4) {
            if let icon { Image(systemName: icon).font(.system(size: icon == "circle.fill" ? 6 : 10, weight: .bold)) }
            Text(title).lineLimit(1).font(.ui(11, .semibold))
        }.foregroundStyle(tone).padding(.horizontal, 9).padding(.vertical, 4)
            .background(tone.opacity(0.13), in: Capsule())
    }
}
struct Primary: PrimitiveButtonStyle {
    @AppStorage(Accent.key) private var accentHex = Accent.standard
    @AppStorage(Theme.key) private var style = Theme.standard
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tall) private var tall
    var danger = false
    func makeBody(configuration: Configuration) -> some View {
        let _ = accentHex
        let oled = style == Theme.oled.rawValue && scheme == .dark
        // The brand button is aqua teal with navy text; any other accent keeps the system look.
        let branded = !danger && accentHex.caseInsensitiveCompare(Brand.accentHex) == .orderedSame
        let fill =
            danger ? Color(red: 0.78, green: 0.19, blue: 0.28)
            : branded ? Brand.teal : oled ? Color.accentButton : Color.accentFill
        let size: ControlSize = Touch.on && !tall ? .regular : .large
        if oled {
            Button(configuration).buttonStyle(OLEDButton(fill: fill, text: branded ? Brand.navy : .white))
                .controlSize(size).fontWeight(.semibold)
        } else {
            Button(configuration).lineLimit(1).buttonStyle(.glassProminent).controlSize(size).fontWeight(.semibold)
                .tint(fill).foregroundStyle(branded ? Brand.navy : .white)
        }
    }
}
struct Quiet: PrimitiveButtonStyle {
    @AppStorage(Theme.key) private var style = Theme.standard
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tall) private var tall
    var small = false
    func makeBody(configuration: Configuration) -> some View {
        let size: ControlSize = small ? .small : Touch.on && !tall ? .regular : .large
        if style == Theme.oled.rawValue && scheme == .dark {
            Button(configuration).buttonStyle(OLEDButton()).controlSize(size).fontWeight(.medium)
        } else {
            Button(configuration).lineLimit(1).foregroundStyle(configuration.role == .destructive ? Color.coral : Color.accent)
                .buttonStyle(.glass).controlSize(size).fontWeight(.medium).clearGlass()
        }
    }
}
struct IconBox: View {
    let name: String
    var tint: Color = .accent
    var size: CGFloat = Touch.size(34, 36)
    var body: some View {
        Image(systemName: name).symbolRenderingMode(.hierarchical)
            .font(.system(size: size * 0.46, weight: .semibold)).foregroundStyle(tint)
            .frame(width: size, height: size).background(
                LinearGradient(colors: [tint.opacity(0.24), tint.opacity(0.10)], startPoint: .top, endPoint: .bottom),
                in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
    }
}
struct RowHover<Content: View>: View {
    @AppStorage(Accent.key) private var accentHex = Accent.standard
    @State private var over = false
    var selected = false
    @ViewBuilder var content: () -> Content
    var body: some View {
        let _ = accentHex
        content().frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 11).padding(.horizontal, 11)
            .background(
                Color.pick(selected ? 0.16 : over ? 0.07 : 0),
                in: RoundedRectangle(cornerRadius: Touch.size(13, 20), style: .continuous)
            )
            .padding(.horizontal, 5).padding(.vertical, 1).contentShape(Rectangle())
            .onHover { over = $0 }.animation(.easeOut(duration: 0.12), value: over)
            .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
struct SearchBox: View {
    @AppStorage(Accent.key) private var accentHex = Accent.standard
    @Binding var text: String
    var hint = "Search"
    @FocusState var focus: Bool
    var body: some View {
        let _ = accentHex
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(Color.dim)
            TextField(hint, text: $text).textFieldStyle(.plain).technical().focused($focus)
            if !text.isEmpty {
                Button("Clear", systemImage: "xmark.circle.fill") { text = "" }.labelStyle(.iconOnly).buttonStyle(
                    .plain)
            } else if !Touch.on {
                Text("⌘F").smallText()
            }
            Button("Find") { focus = true }.keyboardShortcut("f").frame(width: 0, height: 0).opacity(0)
                .accessibilityHidden(true)
        }.padding(.horizontal, Touch.size(10, 13)).frame(minHeight: Touch.size(34, 42))
            .background(Color.soft.opacity(0.75), in: Capsule())
            .overlay(Capsule().strokeBorder(focus ? Color.accent : Color.hair.opacity(0.8)))
    }
}
struct EmptyCard: View {
    var image: String
    var title: String
    var hint: String
    var body: some View {
        VStack(spacing: 10) {
            IconBox(name: image, tint: .dim, size: 43)
            Text(title).titleFont(15)
            Text(hint).smallText().multilineTextAlignment(.center).frame(maxWidth: 430)
        }.frame(maxWidth: .infinity).padding(.vertical, 32)
    }
}
struct Notice: View {
    let message: String
    var icon = "info.circle.fill"
    var tint: Color = .ice
    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: icon).font(.ui(13)).foregroundStyle(tint)
            Text(message).font(.ui(12)).lineSpacing(2).textSelection(.enabled).fixedSize(
                horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }.padding(Touch.size(12, 14)).background(
            tint.opacity(0.09), in: RoundedRectangle(cornerRadius: Touch.size(14, 18), style: .continuous))
    }
}
enum Format {
    static func rate(_ mbps: Double?) -> (String, String) {
        guard let value = mbps else { return ("—", "Mbps") }
        if value >= 1000 { return (String(format: "%.2f", value / 1000), "Gbps") }
        if value > 0 && value < 1 { return (String(format: "%.1f", value * 1000), "Kbps") }
        return (String(format: "%.2f", value), "Mbps")
    }
    static func bytes(_ raw: String?) -> String {
        guard let raw, let bytes = Int64(raw) else { return "—" }
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
    static func date(_ value: String) -> String {
        if let time = Double(value), time > 1_000_000_000 {
            return Date(timeIntervalSince1970: time).formatted(date: .abbreviated, time: .shortened)
        }
        return value
    }
}
