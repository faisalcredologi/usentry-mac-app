import SwiftUI

// Everything that differs between the Mac and the iPhone and iPad apps, in one place.
#if os(macOS)
    import AppKit
    typealias PlatformColor = NSColor
    let thisDevice = "this Mac"
#else
    import UIKit
    typealias PlatformColor = UIColor
    let thisDevice = "this device"
#endif

enum Touch {
    #if os(macOS)
        static let on = false
    #else
        static let on = true
    #endif
    /// The kind of device, for words like “iPhone”. Layouts use `handset` or `narrow` instead.
    @MainActor static var phone: Bool {
        #if os(macOS)
            false
        #else
            UIDevice.current.userInterfaceIdiom == .phone
        #endif
    }
    /// A size for pointer use and a larger one for fingers.
    static func size(_ pointer: CGFloat, _ finger: CGFloat) -> CGFloat { on ? finger : pointer }
    /// Corner and margin of every card on iPhone and iPad. The corner matches the system's grouped lists.
    static let card: CGFloat = 26
    static let inset: CGFloat = 16
    /// Where row text starts after its icon, so separators line up with it.
    static let rowText: CGFloat = on ? 66 : 62
}

enum Clipboard {
    static func copy(_ text: String) {
        #if os(macOS)
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
        #else
            UIPasteboard.general.string = text
        #endif
    }
}

extension Color {
    init(platform color: PlatformColor) {
        #if os(macOS)
            self.init(nsColor: color)
        #else
            self.init(uiColor: color)
        #endif
    }
    static func adaptive(_ light: PlatformColor, _ dark: PlatformColor) -> Color {
        #if os(macOS)
            Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light })
        #else
            Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
        #endif
    }
}
extension PlatformColor {
    static func rgb(_ r: Double, _ g: Double, _ b: Double, _ alpha: Double = 1) -> PlatformColor {
        #if os(macOS)
            NSColor(srgbRed: r, green: g, blue: b, alpha: alpha)
        #else
            UIColor(red: r, green: g, blue: b, alpha: alpha)
        #endif
    }
}

extension Font {
    /// Compact fixed sizes on the Mac. On iPhone and iPad these become text styles,
    /// so they are comfortable to read and follow the person's text size setting.
    static func ui(_ size: CGFloat, _ weight: Font.Weight = .regular, design: Font.Design = .default) -> Font {
        #if os(macOS)
            return design == .default ? Brand.text(size, weight) : .system(size: size, weight: weight, design: design)
        #else
            let style: Font.TextStyle =
                switch size {
                case ..<11.2: .caption
                case ..<12.3: .footnote
                case ..<13.7: .subheadline
                case ..<16: .callout
                case ..<18: .headline
                case ..<21: .title3
                case ..<24: .title2
                case ..<31: .title
                default: .largeTitle
                }
            return .system(style, design: design).weight(weight)
        #endif
    }
}

extension EnvironmentValues {
    /// Phone-width layouts. Always false on the Mac.
    @Entry var narrow = false
    /// The one-column layout. True when the window is narrower than 780 points.
    @Entry var compact = false
    /// The one-column layout with tabs. Follows the room there is, not the device: an iPhone Duo
    /// has it while closed and loses it when opened, with the app running.
    @Entry var handset = false
    /// Full-height buttons for footers and main actions.
    @Entry var tall = false
}

/// Side margins of a page. On a closed iPhone Duo the bar at the side is margin enough on its edge.
struct Gutter: ViewModifier {
    let width: CGFloat
    func body(content: Content) -> some View {
        #if os(iOS)
            if #available(iOS 27.1, *) {
                content.modifier(Beside(width: width))
            } else {
                content.padding(.horizontal, width)
            }
        #else
            content.padding(.horizontal, width)
        #endif
    }
    #if os(iOS)
        @available(iOS 27.1, *) private struct Beside: ViewModifier {
            @Environment(\.toolbarVerticalEdge) private var edge
            @Environment(\.handset) private var handset
            let width: CGFloat
            func body(content: Content) -> some View {
                content.padding(.leading, handset && edge == .leading ? 0 : width)
                    .padding(.trailing, handset && edge == .trailing ? 0 : width)
            }
        }
    #endif
}
extension View {
    func gutter(_ width: CGFloat) -> some View { modifier(Gutter(width: width)) }
}

/// Publishes the available width as `compact` and `narrow`.
struct Measured: ViewModifier {
    @State private var width: CGFloat = Touch.on ? 390 : 1000
    func body(content: Content) -> some View {
        content.onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .environment(\.compact, width < 780).environment(\.narrow, Touch.on && width < 600)
    }
}

extension View {
    /// A sheet with its own scrolling and footer.
    @ViewBuilder func sheetFrame(_ width: CGFloat, _ height: CGFloat) -> some View {
        #if os(macOS)
            frame(width: width, height: height)
        #else
            frame(maxWidth: .infinity, maxHeight: .infinity).modifier(Measured()).presentationSizing(.page)
        #endif
    }
    /// A sheet that is as tall as its content. Scrolls on iPhone and iPad, and on a Mac if it `grows` past the screen.
    @ViewBuilder func sheetFit(
        _ width: CGFloat, padding: CGFloat, height: CGFloat = 560, short: Bool = false, grows: Bool = false
    ) -> some View {
        #if os(macOS)
            if grows {
                ScrollView { self.padding(padding) }.scrollBounceBehavior(.basedOnSize).frame(width: width)
                    .frame(maxHeight: max(480, (NSScreen.main?.visibleFrame.height ?? 900) - 70))
                    .fixedSize(horizontal: false, vertical: true).sheetSurface()
            } else {
                self.padding(padding).frame(width: width).sheetSurface()
            }
        #else
            ScrollView { self.padding(16).padding(.top, 4) }.scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)
                .modifier(Measured()).sheetSurface(edge: short).presentationSizing(SheetSize(height: short ? 320 : height))
                .presentationDetents(short ? [.height(320), .large] : [.large])
        #endif
    }
    @ViewBuilder func checkStyle() -> some View {
        #if os(macOS)
            toggleStyle(.checkbox)
        #else
            switches()
        #endif
    }
    /// For addresses, ports, keys and phrases: no autocorrection and no capital letters.
    @ViewBuilder func technical() -> some View {
        #if os(macOS)
            self
        #else
            autocorrectionDisabled().textInputAutocapitalization(.never).keyboardType(.asciiCapable)
        #endif
    }
}

extension View {
    /// The title bar of a sheet. iPhone and iPad use the system bar with one close button in one place.
    /// The Mac sheets draw their own header.
    @ViewBuilder func sheetBar(
        _ title: String, _ subtitle: String = "", closable: Bool = true, close: @escaping () -> Void
    ) -> some View {
        #if os(macOS)
            self
        #else
            NavigationStack {
                navigationTitle(title).navigationSubtitle(subtitle).toolbarTitleDisplayMode(.inline)
                    .titleFade()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(role: .close, action: close).disabled(!closable).tint(Color.ink)
                        }
                    }
            }
        #endif
    }
    /// Soft top edge for a scrolling page or sheet, in place of the system's hard line.
    @ViewBuilder func titleFade(_ tone: Color = .accent, strength: Double = 0.6, depth: CGFloat = 28) -> some View {
        #if os(macOS)
            self
        #else
            scrollEdgeEffectStyle(.soft, for: .top).overlay { TitleFade(tone: tone, strength: strength, depth: depth) }
        #endif
    }
    /// Runs once the on-screen keyboard is up, for a field the system does not scroll to by itself.
    @ViewBuilder func onKeyboard(_ act: @escaping () -> Void) -> some View {
        #if os(macOS)
            self
        #else
            onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in act() }
        #endif
    }
    /// Actions under a sheet. They float over the content on iPhone and iPad, and sit below a line on the Mac.
    @ViewBuilder func sheetActions<Bar: View>(@ViewBuilder _ bar: () -> Bar) -> some View {
        #if os(macOS)
            VStack(spacing: 0) {
                self
                Divider()
                bar()
            }
        #else
            safeAreaBar(edge: .bottom, spacing: 0) { bar() }.scrollEdgeEffectStyle(.soft, for: .bottom)
        #endif
    }
    /// Toggles in one color everywhere on iPhone and iPad.
    @ViewBuilder func switches() -> some View {
        #if os(macOS)
            self
        #else
            toggleStyle(FormSwitch())
        #endif
    }
    /// A button inside a card or page takes the full width on a phone.
    func wideOnPhone() -> some View { modifier(WideOnPhone()) }
}
#if !os(macOS)
    /// An iPad sheet as tall as what it holds. iPhone sheets follow their detents.
    private struct SheetSize: PresentationSizing {
        let height: CGFloat
        func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize {
            ProposedViewSize(width: 580, height: height)
        }
    }
    /// Content fades into the background it sits on before it reaches the title and any pinned controls.
    struct TitleFade: View {
        var tone: Color
        var strength: Double
        var depth: CGFloat
        var body: some View {
            GeometryReader { area in
                let height = max(1, area.safeAreaInsets.top + 2)
                Ambient(tone: tone, strength: strength)
                    .mask(alignment: .top) {
                        LinearGradient(
                            stops: [.init(color: .black, location: max(0, 1 - depth / height)), .init(color: .clear, location: 1)],
                            startPoint: .top, endPoint: .bottom
                        ).frame(height: height)
                    }.ignoresSafeArea()
            }.allowsHitTesting(false).accessibilityHidden(true)
        }
    }
#endif
private struct WideOnPhone: ViewModifier {
    @Environment(\.narrow) private var narrow
    func body(content: Content) -> some View { content.buttonSizing(narrow ? .flexible : .automatic) }
}
#if os(iOS)
    struct FormSwitch: ToggleStyle {
        @AppStorage(Accent.key) private var accentHex = Accent.standard
        func makeBody(configuration: Configuration) -> some View {
            let _ = accentHex
            Toggle(configuration).toggleStyle(.switch).tint(Color.accentFill).padding(.trailing, 2)
        }
    }
#endif

/// The largest sensible height for a tall sheet on the current screen.
@MainActor func screenHeight(_ low: CGFloat, _ high: CGFloat, margin: CGFloat) -> CGFloat {
    #if os(macOS)
        min(high, max(low, (NSScreen.main?.visibleFrame.height ?? 820) - margin))
    #else
        high
    #endif
}

/// Buttons in a row, or stacked at full width when a phone is too narrow for them.
struct ActionBar<Content: View>: View {
    @Environment(\.narrow) private var narrow
    var spacing: CGFloat = 12
    @ViewBuilder var content: () -> Content
    var body: some View {
        if narrow {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { content() }
                VStack(spacing: 10) { content() }.fixedSize(horizontal: false, vertical: true)
            }.buttonSizing(.flexible).frame(maxWidth: .infinity).environment(\.tall, true)
        } else {
            HStack(spacing: spacing) { content() }.environment(\.tall, true)
        }
    }
}

/// A row, or a column on a phone.
struct Adaptive<Content: View>: View {
    @Environment(\.narrow) private var narrow
    var alignment: VerticalAlignment = .center
    var spacing: CGFloat = 12
    @ViewBuilder var content: () -> Content
    var body: some View {
        let layout =
            narrow
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: alignment, spacing: spacing))
        layout { content() }
    }
}

/// Pushes a row's control to the edge. Takes no room once the row has become a column.
struct RowSpacer: View {
    @Environment(\.narrow) private var narrow
    var body: some View { if !narrow { Spacer(minLength: 0) } }
}
struct RowWidth: ViewModifier {
    @Environment(\.narrow) private var narrow
    let width: CGFloat
    func body(content: Content) -> some View { content.frame(width: narrow ? nil : width) }
}
