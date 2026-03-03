// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "macos-file-associations",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "MacOSFileAssociations", targets: ["MacOSFileAssociations"])
    ],
    targets: [
        .executableTarget(
            name: "MacOSFileAssociations",
            path: "Sources/MacOSFileAssociations"
        )
    ]
)
