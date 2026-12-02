// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Equinox",
    platforms: [
        .macOS("14.2")
    ],
    products: [
        .library(name: "EquinoxDSP", targets: ["EquinoxDSP"]),
        .library(name: "EquinoxAudio", targets: ["EquinoxAudio"]),
        .library(name: "EquinoxCore", targets: ["EquinoxCore"]),
        .executable(name: "EquinoxApp", targets: ["EquinoxApp"])
    ],
    targets: [
        .target(
            name: "EquinoxDSP",
            dependencies: [],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .target(
            name: "EquinoxAudio",
            dependencies: ["EquinoxDSP"],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .target(
            name: "EquinoxCore",
            dependencies: ["EquinoxDSP"],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .executableTarget(
            name: "EquinoxApp",
            dependencies: ["EquinoxDSP", "EquinoxAudio", "EquinoxCore"],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .testTarget(
            name: "EquinoxDSPTests",
            dependencies: ["EquinoxDSP"],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .testTarget(
            name: "EquinoxCoreTests",
            dependencies: ["EquinoxCore", "EquinoxDSP"],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        )
    ]
)
