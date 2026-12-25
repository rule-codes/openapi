// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "openapi",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "OpenAPI", targets: ["OpenAPI"]),
        .library(name: "OpenAPI Interface", targets: ["OpenAPI Interface"]),
        .library(name: "OpenAPI Interface Command", targets: ["OpenAPI Interface Command"]),
    ],
    traits: [
        .trait(
            name: "Command",
            description: "OpenAPI Interface Command: the command with which a vendor's package writes and checks its own interface"
        )
    ],
    dependencies: [
        .package(
            url: "https://github.com/rule-codes/ietf-rfc-8259",
            branch: "main",
            traits: [.trait(name: "YAML", condition: .when(traits: ["Command"]))]
        ),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-5321", branch: "main"),
        .package(url: "https://github.com/rule-codes/json-schema", branch: "main"),
        .package(url: "https://github.com/rule-codes/version", branch: "main", traits: ["Parser"]),
        .package(url: "https://github.com/rule-codes/command", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
    ],
    targets: [
        .target(
            name: "OpenAPI",
            dependencies: [
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 5321", package: "ietf-rfc-5321"),
                .product(name: "JSON Schema", package: "json-schema"),
                .product(name: "Version", package: "version"),
            ]
        ),
        .target(
            name: "OpenAPI Interface",
            dependencies: [
                .target(name: "OpenAPI")
            ]
        ),
        .target(
            name: "OpenAPI Interface Command",
            dependencies: [
                .target(name: "OpenAPI Interface"),
                .product(name: "IETF RFC 8259 YAML", package: "ietf-rfc-8259", condition: .when(traits: ["Command"])),
                .product(name: "Command", package: "command", condition: .when(traits: ["Command"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Command"])),
            ]
        ),
        .testTarget(
            name: "OpenAPI Tests",
            dependencies: [
                .target(name: "OpenAPI")
            ]
        ),
        .testTarget(
            name: "OpenAPI Interface Tests",
            dependencies: [
                .target(name: "OpenAPI Interface")
            ]
        ),
        .testTarget(
            name: "OpenAPI Interface Command Tests",
            dependencies: [
                .target(name: "OpenAPI Interface Command"),
                .product(name: "Command", package: "command", condition: .when(traits: ["Command"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Command"])),
                .product(name: "File System Test Support", package: "file-system", condition: .when(traits: ["Command"])),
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
