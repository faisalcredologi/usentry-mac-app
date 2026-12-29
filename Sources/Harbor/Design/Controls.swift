import SwiftUI

/// Draws the saved state rather than the attempted one: a switch that opens a review
/// must never look flipped before the change is applied.

struct HarborSwitch: ToggleStyle {
    @AppStorage(Accent.key) private var accentHex = Accent.standard
    var compact = false
    func makeBody(configuration: Configuration) -> some View {
        let _ = accentHex
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 9) {
                if !compact { configuration.label }
                #if os(iOS)
                // The system switch, shown only. The tap goes to the button around it.
                Toggle("", isOn: .constant(configuration.isOn)).labelsHidden().toggleStyle(.switch)
                    .tint(Color.accentFill).padding(.trailing, 2).allowsHitTesting(false).accessibilityHidden(true)
                #else
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule().fill(configuration.isOn ? AnyShapeStyle(Color.accentFill.gradient) : AnyShapeStyle(Color.dim.opacity(0.32)))
                        .frame(width: 40, height: 22)
                    Capsule().fill(.white).shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                        .frame(width: 23, height: 18).padding(2)
                }.animation(.snappy(duration: 0.2), value: configuration.isOn)
                #endif
            }.contentShape(Rectangle())
        }.buttonStyle(.plain)
            .accessibilityLabel("Enabled")
            .accessibilityValue(configuration.isOn ? "On" : "Off")
    }
}

/// The uSentry shield on a navy tile. Matches the app icon.
struct AppMark: View {
    var size: CGFloat = 34
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous).fill(
                LinearGradient(colors: [Brand.slate, Brand.navy], startPoint: .top, endPoint: .bottom))
            SentryMark().padding(size * 0.15)
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .strokeBorder(Brand.teal.opacity(0.22), lineWidth: 0.5)
        }.frame(width: size, height: size).accessibilityHidden(true)
    }
}

/// A row of filters that share one piece of glass. The selection slides between them.
struct GlassTabs<ID: Hashable>: View {
    @AppStorage(Accent.key) private var accentHex = Accent.standard
    struct Item: Identifiable {
        let id: ID
        let title: String
        var count: Int? = nil
    }
    let items: [Item]
    @Binding var selection: ID
    /// Equal segments across the whole width.
    var fill = false
    /// Leaves the capsule to a scrolling strip.
    var bare = false
    @Namespace private var space
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        let _ = accentHex
        if bare { segments } else { segments.glazed(.regular, in: .capsule, fill: OLED.control) }
    }
    var segments: some View {
        HStack(spacing: 2) {
            ForEach(items) { item in
                let active = selection == item.id
                Button {
                    withAnimation(still ? nil : .snappy(duration: 0.25)) { selection = item.id }
                } label: {
                    HStack(spacing: 6) {
                        Text(item.title).font(.ui(12.5, active ? .semibold : .medium))
                        if let count = item.count {
                            Text(String(count)).font(.ui(11, .semibold)).monospacedDigit()
                                .foregroundStyle(active ? Color.accent : Color.dim)
                        }
                    }.foregroundStyle(active ? Color.ink : Color.dim).lineLimit(1)
                        .fixedSize(horizontal: !fill, vertical: true).minimumScaleFactor(0.8)
                        .padding(.horizontal, fill ? 4 : Touch.size(12, 14)).frame(maxWidth: fill ? .infinity : nil)
                        .frame(minHeight: Touch.size(28, 36))
                        .background {
                            if active {
                                Capsule().fill(Color.pick(0.18)).matchedGeometryEffect(id: "tab", in: space)
                            }
                        }.contentShape(Capsule())
                }.buttonStyle(.plain).accessibilityAddTraits(active ? .isSelected : []).id(item.id)
            }
        }.padding(4)
    }
}
