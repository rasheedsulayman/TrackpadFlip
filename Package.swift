// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TrackpadFlip",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "TrackpadFlip", targets: ["TrackpadFlip"]),
    ],
    targets: [
        // Everything testable: models, orientation rules, app state and the system adapters.
        .target(name: "TrackpadFlipCore"),
        // The SwiftUI menu bar app.
        .executableTarget(name: "TrackpadFlip", dependencies: ["TrackpadFlipCore"]),
        .testTarget(name: "TrackpadFlipCoreTests", dependencies: ["TrackpadFlipCore"]),
    ]
)
