// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "TidyFlow",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "TidyFlow", targets: ["TidyFlow"]),
        .executable(name: "TidyFlowCoreChecks", targets: ["TidyFlowCoreChecks"]),
        .library(name: "TidyFlowCore", targets: ["TidyFlowCore"])
    ],
    targets: [
        .executableTarget(
            name: "TidyFlow",
            dependencies: ["TidyFlowCore"]
        ),
        .executableTarget(
            name: "TidyFlowCoreChecks",
            dependencies: ["TidyFlowCore"]
        ),
        .target(name: "TidyFlowCore")
    ]
)
