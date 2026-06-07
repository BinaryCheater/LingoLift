// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "LingoLift",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "LingoLift", targets: ["LingoLiftApp"]),
        .library(name: "LingoLiftCore", targets: ["LingoLiftCore"])
    ],
    targets: [
        .target(name: "LingoLiftCore"),
        .executableTarget(
            name: "LingoLiftApp",
            dependencies: ["LingoLiftCore"],
            resources: [
                .copy("Resources")
            ]
        ),
        .testTarget(
            name: "LingoLiftCoreTests",
            dependencies: ["LingoLiftCore"]
        ),
        .testTarget(
            name: "LingoLiftAppTests",
            dependencies: ["LingoLiftApp"]
        )
    ]
)
