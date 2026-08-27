// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DesktopAvatarToy",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "DesktopAvatar", targets: ["DesktopAvatar"])
    ],
    targets: [
        .executableTarget(
            name: "DesktopAvatar",
            path: "Sources/DesktopAvatar"
        ),
        .testTarget(
            name: "DesktopAvatarTests",
            dependencies: ["DesktopAvatar"],
            path: "Tests/DesktopAvatarTests"
        )
    ],
    swiftLanguageModes: [.v5]
)
