// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Studi0Clean",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .executable(
            name: "Studi0Clean",
            targets: ["Studi0Clean"]
        ),
    ],
    targets: [
        .executableTarget(
            name: "Studi0Clean",
            resources: [
                .process("Resources"),
            ]
        ),
        .testTarget(
            name: "Studi0CleanTests",
            dependencies: ["Studi0Clean"]
        ),
    ]
)
