// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "MikroTikMonitor",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "MikroTikMonitor",
            path: "Sources/MikroTikMonitor"
        )
    ]
)
