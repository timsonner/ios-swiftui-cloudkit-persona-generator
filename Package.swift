// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "PersonaGenerator",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "PersonaCore", targets: ["PersonaCore"]),
        .library(name: "PersonaGenerator", targets: ["PersonaGenerator"]),
    ],
    targets: [
        .target(
            name: "PersonaCore",
            path: "Sources/PersonaCore"
        ),
        .target(
            name: "PersonaGenerator",
            dependencies: ["PersonaCore"],
            path: "Sources/PersonaGenerator",
            resources: [
                .process("Resources"),
            ]
        ),
        .testTarget(
            name: "PersonaCoreTests",
            dependencies: ["PersonaCore"],
            path: "Tests/PersonaCoreTests"
        ),
    ]
)