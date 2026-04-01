// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MacMagic",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "MacMagic",
            path: "Sources/MacMagic"
        )
    ]
)
