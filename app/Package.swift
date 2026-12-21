// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Intermezzo",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "IntermezzoKit", targets: ["IntermezzoKit"]),
        .executable(name: "Intermezzo", targets: ["IntermezzoApp"]),
    ],
    dependencies: [
        // Downloads, verifies (EdDSA) and installs new releases; see docs/NOTARIZATION.md.
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.11.0"),
    ],
    targets: [
        .target(name: "IntermezzoKit"),
        .executableTarget(
            name: "IntermezzoApp",
            dependencies: ["IntermezzoKit", .product(name: "Sparkle", package: "Sparkle")],
            // Sparkle.framework is embedded in Contents/Frameworks by scripts/build_app.sh.
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        .testTarget(
            name: "IntermezzoKitTests",
            dependencies: ["IntermezzoKit"]
        ),
    ]
)
