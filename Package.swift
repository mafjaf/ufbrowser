// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "UFbrowser",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "UFbrowser",
            path: "Sources/UFbrowser"
        )
    ]
)
