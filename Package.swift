// swift-tools-version: 6.2
import PackageDescription
let package = Package(name: "uSentry", platforms: [.macOS(.v26)], targets: [
    .executableTarget(name: "uSentry", exclude: ["PrivacyInfo.xcprivacy"]),
    .testTarget(name: "uSentryTests", dependencies: ["uSentry"], resources: [.copy("Fixtures")])
], swiftLanguageModes: [.v5])
