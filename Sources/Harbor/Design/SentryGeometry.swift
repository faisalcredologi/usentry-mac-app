import CoreGraphics
import Foundation

/// The uSentry shield, drawn in one place so the app, its icon and the docs artwork match.
/// Every coordinate lives in a 1024 × 1024 box with the origin at the top left.
enum SentryGeometry {
    static let box: CGFloat = 1024

    // The palette from the brand board.
    static let navy = CGColor(srgbRed: 10 / 255, green: 17 / 255, blue: 40 / 255, alpha: 1)  // #0A1128
    static let slate = CGColor(srgbRed: 27 / 255, green: 38 / 255, blue: 59 / 255, alpha: 1)  // #1B263B
    static let teal = CGColor(srgbRed: 0, green: 229 / 255, blue: 181 / 255, alpha: 1)  // #00E5B5
    static let blue = CGColor(srgbRed: 0, green: 180 / 255, blue: 216 / 255, alpha: 1)  // #00B4D8
    static let coral = CGColor(srgbRed: 1, green: 107 / 255, blue: 53 / 255, alpha: 1)  // #FF6B35
    static let ice = CGColor(srgbRed: 248 / 255, green: 250 / 255, blue: 252 / 255, alpha: 1)  // #F8FAFC

    /// The badge: a flat top with soft corners and sides that taper to a point.
    static let shield: CGPath = {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 332, y: 150))
        p.addLine(to: CGPoint(x: 692, y: 150))
        p.addQuadCurve(to: CGPoint(x: 812, y: 270), control: CGPoint(x: 812, y: 150))
        p.addCurve(to: CGPoint(x: 512, y: 930), control1: CGPoint(x: 812, y: 560), control2: CGPoint(x: 690, y: 800))
        p.addCurve(to: CGPoint(x: 212, y: 270), control1: CGPoint(x: 334, y: 800), control2: CGPoint(x: 212, y: 560))
        p.addQuadCurve(to: CGPoint(x: 332, y: 150), control: CGPoint(x: 212, y: 150))
        p.closeSubpath()
        return p
    }()

    struct Node {
        let point: CGPoint
        let radius: CGFloat
        let color: CGColor
    }

    /// The AI Agent Core, at the center of the rings.
    static let core = CGPoint(x: 505, y: 560)

    /// The core plus the four network nodes.
    static let nodes: [Node] = [
        Node(point: core, radius: 76, color: coral),
        Node(point: CGPoint(x: 740, y: 354), radius: 34, color: coral),
        Node(point: CGPoint(x: 512, y: 252), radius: 28, color: teal),
        Node(point: CGPoint(x: 700, y: 640), radius: 26, color: blue),
        Node(point: CGPoint(x: 352, y: 716), radius: 26, color: blue),
    ]

    /// Broken rings around the core: radius, start angle, end angle in degrees, line width.
    static let arcs: [(radius: CGFloat, start: CGFloat, end: CGFloat, width: CGFloat, color: CGColor)] = [
        (135, 110, 320, 24, teal),
        (205, 20, 95, 20, blue),
        (205, 150, 260, 20, blue),
        (275, 200, 345, 18, blue),
    ]

    static func degrees(_ value: CGFloat) -> CGFloat { value * .pi / 180 }

    /// Draws the mark centered in `rect`: the stroked shield, the connector, the rings and the nodes.
    /// The context is expected to use a top-left origin, as SwiftUI and the icon generator both do.
    static func drawMark(in ctx: CGContext, rect: CGRect, stroke: CGFloat = 86, glow: Bool = false) {
        let s = min(rect.width, rect.height) / box
        ctx.saveGState()
        ctx.translateBy(x: rect.midX - box / 2 * s, y: rect.midY - box / 2 * s)
        ctx.scaleBy(x: s, y: s)

        if glow {
            let colors = [teal.copy(alpha: 0.4)!, teal.copy(alpha: 0)!] as CFArray
            let halo = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
            ctx.drawRadialGradient(
                halo, startCenter: CGPoint(x: 512, y: 512), startRadius: 0,
                endCenter: CGPoint(x: 512, y: 512), endRadius: 600, options: [])
        }

        let space = CGColorSpaceCreateDeviceRGB()
        let gradient = CGGradient(colorsSpace: space, colors: [teal, blue] as CFArray, locations: [0, 1])!

        // The shield is an outline: stroke it, then fill the stroke with the gradient.
        ctx.saveGState()
        ctx.addPath(shield)
        ctx.setLineWidth(stroke)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        ctx.replacePathWithStrokedPath()
        ctx.clip()
        ctx.drawLinearGradient(
            gradient, start: CGPoint(x: 212, y: 150), end: CGPoint(x: 812, y: 930), options: [])
        ctx.restoreGState()

        // The line from the core to the upper-right node.
        ctx.saveGState()
        ctx.setStrokeColor(coral.copy(alpha: 0.7)!)
        ctx.setLineWidth(16)
        ctx.setLineCap(.round)
        ctx.move(to: core)
        ctx.addLine(to: CGPoint(x: 740, y: 354))
        ctx.strokePath()
        ctx.restoreGState()

        for arc in arcs {
            ctx.saveGState()
            ctx.setStrokeColor(arc.color.copy(alpha: 0.9)!)
            ctx.setLineWidth(arc.width)
            ctx.setLineCap(.round)
            ctx.addArc(
                center: core, radius: arc.radius, startAngle: degrees(arc.start), endAngle: degrees(arc.end),
                clockwise: false)
            ctx.strokePath()
            ctx.restoreGState()
        }

        for node in nodes {
            ctx.setFillColor(node.color)
            ctx.fillEllipse(
                in: CGRect(
                    x: node.point.x - node.radius, y: node.point.y - node.radius,
                    width: node.radius * 2, height: node.radius * 2))
        }
        // A specular highlight makes the core read as an eye.
        ctx.setFillColor(ice.copy(alpha: 0.9)!)
        ctx.fillEllipse(in: CGRect(x: core.x - 36, y: core.y - 36, width: 26, height: 26))

        ctx.restoreGState()
    }

    /// The app icon: a navy squircle, a teal halo and the mark.
    static func drawIcon(in ctx: CGContext, size: CGFloat) {
        let rect = CGRect(x: 0, y: 0, width: size, height: size)
        ctx.saveGState()
        // Top-left origin, as everywhere else in this file.
        ctx.translateBy(x: 0, y: size)
        ctx.scaleBy(x: 1, y: -1)

        let corner = size * 0.235
        let shape = CGPath(
            roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)
        ctx.addPath(shape)
        ctx.clip()
        let space = CGColorSpaceCreateDeviceRGB()
        let background = CGGradient(
            colorsSpace: space, colors: [slate, navy] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(background, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: size), options: [])

        let halo = CGGradient(
            colorsSpace: space, colors: [teal.copy(alpha: 0.22)!, teal.copy(alpha: 0)!] as CFArray,
            locations: [0, 1])!
        ctx.drawRadialGradient(
            halo, startCenter: CGPoint(x: size / 2, y: size / 2), startRadius: 0,
            endCenter: CGPoint(x: size / 2, y: size / 2), endRadius: size * 0.55, options: [])

        let inset = size * 0.10
        drawMark(in: ctx, rect: rect.insetBy(dx: inset, dy: inset), stroke: 86)
        ctx.restoreGState()
    }
}
