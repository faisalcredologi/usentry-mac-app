import AppKit
import CoreGraphics
import Foundation

// Renders the uSentry app icon from SentryGeometry.
// Build and run from the repo root:
//   swiftc -o /tmp/make-icon Scripts/make-icon.swift Sources/Harbor/Design/SentryGeometry.swift
//   /tmp/make-icon docs/brand/app-icon.png && iconutil -c icns uSentry.iconset -o uSentry.icns
@main
enum MakeIcon {
    static func main() throws {
        let arguments = CommandLine.arguments
        let preview = arguments.count > 1 ? arguments[1] : "docs/brand/app-icon.png"

        func render(_ size: Int) -> Data? {
            guard
                let ctx = CGContext(
                    data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return nil }
            SentryGeometry.drawIcon(in: ctx, size: CGFloat(size))
            guard let image = ctx.makeImage() else { return nil }
            return NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
        }

        let set = "uSentry.iconset"
        try? FileManager.default.removeItem(atPath: set)
        try FileManager.default.createDirectory(atPath: set, withIntermediateDirectories: true)
        let entries: [(name: String, size: Int)] = [
            ("icon_16x16", 16), ("icon_16x16@2x", 32), ("icon_32x32", 32), ("icon_32x32@2x", 64),
            ("icon_128x128", 128), ("icon_128x128@2x", 256), ("icon_256x256", 256),
            ("icon_256x256@2x", 512), ("icon_512x512", 512), ("icon_512x512@2x", 1024),
        ]
        for entry in entries {
            guard let data = render(entry.size) else { fatalError("could not render \(entry.size)") }
            try data.write(to: URL(fileURLWithPath: "\(set)/\(entry.name).png"))
        }
        try FileManager.default.createDirectory(
            atPath: (preview as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        guard let data = render(512) else { fatalError("could not render the preview") }
        try data.write(to: URL(fileURLWithPath: preview))
        print("iconset + \(preview) ready")
    }
}
