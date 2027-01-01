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
        .library(name: "Git", targets: ["Git"]),
        .library(name: "Git Client", targets: ["Git Client"]),
        .library(name: "Git Command", targets: ["Git Command"]),
        .library(name: "Git Hosting", targets: ["Git Hosting"]),
        .library(name: "Git Hosting Client", targets: ["Git Hosting Client"]),
        .library(name: "Git JSON", targets: ["Git JSON"]),
    ],
    traits: [
        .trait(name: "JSON", description: "Git JSON, which codes Git's values as JSON and takes json"),
        .trait(name: "Checkouts", description: "Git Hosting Client: the checkouts in one folder answer Git.Hosting, over Git.Client and file-system"),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/environment", branch: "main"),
        .package(url: "https://github.com/rule-codes/process", branch: "main"),
        .package(url: "https://github.com/rule-codes/path", branch: "main"),
        .package(url: "https://github.com/rule-codes/time", branch: "main"),
        .package(url: "https://github.com/rule-codes/json", branch: "main"),
        .package(url: "https://github.com/rule-codes/interface", branch: "main"),
        .package(url: "https://github.com/rule-codes/source", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "Git",
            dependencies: [
                .product(name: "Time", package: "time")
            ]
        ),
        .target(
            name: "Git Client",
            dependencies: [
                .target(name: "Git"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Environment", package: "environment"),
                .product(name: "Path", package: "path"),
                .product(name: "Process", package: "process"),
                .product(name: "Time", package: "time"),
            ]
        ),
        .target(
            name: "Git Command",
            dependencies: [
                .target(name: "Git"),
                .product(name: "Path", package: "path"),
            ]
        ),
        .target(
            name: "Git Hosting",
            dependencies: [
                .target(name: "Git"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Interface", package: "interface"),
                .product(name: "Time", package: "time"),
            ]
        ),
        .target(
            name: "Git Hosting Client",
            dependencies: [
                .target(name: "Git"),
                .target(name: "Git Client"),
                .target(name: "Git Hosting"),
                .product(name: "Path", package: "path", condition: .when(traits: ["Checkouts"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Checkouts"])),
            ]
        ),
        .target(
            name: "Git JSON",
            dependencies: [
                .target(name: "Git"),
                .target(name: "Git Hosting"),
                .product(name: "JSON", package: "json", condition: .when(traits: ["JSON"])),
            ]
        ),
        .testTarget(
            name: "Git JSON Tests",
            dependencies: [
                .target(name: "Git"),
                .target(name: "Git Hosting"),
                .target(name: "Git JSON"),
                .product(name: "JSON", package: "json", condition: .when(traits: ["JSON"])),
            ]
        ),
        .testTarget(
            name: "Git Command Tests",
            dependencies: [
                .target(name: "Git"),
                .target(name: "Git Command"),
                .product(name: "Path", package: "path"),
            ]
        ),
        .testTarget(
            name: "Git Hosting Tests",
            dependencies: [
                .target(name: "Git"),
                .target(name: "Git Hosting"),
                .target(name: "Git Client"),
                .target(name: "Git Hosting Client"),
                .product(name: "Interface", package: "interface"),
                .product(name: "Path", package: "path"),
                .product(name: "Source", package: "source"),
                .product(name: "Time", package: "time"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
        .testTarget(
            name: "Git Tests",
            dependencies: [
                .target(name: "Git"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
        .testTarget(
            name: "Git Client Tests",
            dependencies: [
                .target(name: "Git"),
                .target(name: "Git Client"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Environment", package: "environment"),
                .product(name: "Path", package: "path"),
                .product(name: "Process", package: "process"),
                .product(name: "Time", package: "time"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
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
