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
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ietf-rfc-8259", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(url: "https://github.com/rule-codes/json-schema", branch: "main"),
    ],
    targets: [
        .target(
            name: "OpenAPI",
            dependencies: [
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "JSON Schema", package: "json-schema"),
            ]
        ),
        .target(
            name: "OpenAPI Interface",
            dependencies: [
                .target(name: "OpenAPI")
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
