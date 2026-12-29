// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "graphql",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "GraphQL", targets: ["GraphQL"]),
        .library(name: "GraphQL over HTTP", targets: ["GraphQL over HTTP"]),
        .library(name: "GraphQL Interface", targets: ["GraphQL Interface"]),
    ],
    traits: [
        .trait(
            name: "Interface",
            description: "GraphQL over HTTP and GraphQL Interface: requests and replies in JSON, and the fields a caller chooses, with their types"
        )
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/json", branch: "main"),
        .package(url: "https://github.com/rule-codes/lexer", branch: "main"),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/text", branch: "main"),
    ],
    targets: [
        .target(
            name: "GraphQL",
            dependencies: [
                .product(name: "Byte", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Lexer", package: "lexer"),
                .product(name: "Product Macro", package: "product"),
                .product(name: "Text", package: "text"),
            ]
        ),
        .target(
            name: "GraphQL over HTTP",
            dependencies: [
                .target(name: "GraphQL"),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Interface"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Interface"])),
                .product(name: "Text", package: "text", condition: .when(traits: ["Interface"])),
            ]
        ),
        .target(
            name: "GraphQL Interface",
            dependencies: [
                .target(name: "GraphQL"),
                .target(name: "GraphQL over HTTP"),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Interface"])),
            ]
        ),
        .testTarget(name: "GraphQL Tests", dependencies: [.target(name: "GraphQL")]),
        .testTarget(
            name: "GraphQL Interface Tests",
            dependencies: [
                .target(name: "GraphQL Interface"),
                .target(name: "GraphQL over HTTP"),
                .target(name: "GraphQL"),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Interface"])),
                .product(name: "Text", package: "text"),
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
