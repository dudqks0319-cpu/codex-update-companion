// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "CodexUpdateCompanion",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "CodexUpdateCompanion", targets: ["CodexUpdateCompanion"])
    ],
    targets: [
        .target(
            name: "CodexUpdateCompanionCore",
            path: "Sources/CodexUpdateCompanionCore",
            resources: [
                .process("Resources")
            ]
        ),
        .executableTarget(
            name: "CodexUpdateCompanion",
            dependencies: ["CodexUpdateCompanionCore"],
            path: "Sources/CodexUpdateCompanion"
        ),
        .testTarget(
            name: "CodexUpdateCompanionTests",
            dependencies: ["CodexUpdateCompanionCore"],
            path: "Tests/CodexUpdateCompanionTests"
        )
    ]
)
