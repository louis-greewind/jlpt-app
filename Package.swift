// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "NihongoDojo",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "NihongoDojo", targets: ["NihongoDojo"]),
    ],
    targets: [
        .target(
            name: "NihongoDojo",
            path: "NihongoDojo",
            resources: [.process("Resources")],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "NihongoDojoTests",
            dependencies: ["NihongoDojo"],
            path: "Tests/NihongoDojoTests",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
