// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "git",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Git", targets: ["Git"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/process", branch: "main"),
        .package(url: "https://github.com/rule-codes/path", branch: "main"),
    ],
    targets: [
        .target(
            name: "Git",
            dependencies: [
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Path", package: "path"),
                .product(name: "Process", package: "process"),
            ]
        ),
        .testTarget(
            name: "Git Tests",
            dependencies: [
                .target(name: "Git"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Path", package: "path"),
                .product(name: "Process", package: "process"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
