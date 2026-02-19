// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DockQuit",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "DockQuit",
            path: "Sources/DockQuit",
            exclude: ["Resources"]
        )
    ]
)
