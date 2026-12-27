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
        .library(name: "OpenAPI WSDL", targets: ["OpenAPI WSDL"]),
        .library(name: "OpenAPI Interface Command", targets: ["OpenAPI Interface Command"]),
    ],
    traits: [
        .trait(
            name: "Command",
            description: "OpenAPI Interface Command: the command with which a vendor's package writes and checks its own interface"
        ),
        .trait(
            name: "WSDL",
            description: "OpenAPI WSDL: a WSDL 1.1 description of a SOAP service as an OpenAPI description, which the command then takes too"
        ),
        .trait(
            name: "Compiled",
            description: "The test that compiles generated code with warnings as errors, and the packages that such code takes"
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/amazon-event-stream", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/amazon-signature",
            branch: "main",
            traits: [.trait(name: "HTTPClient", condition: .when(traits: ["Compiled"]))]
        ),
        .package(
            url: "https://github.com/rule-codes/http-client",
            branch: "main",
            traits: [.trait(name: "Interface", condition: .when(traits: ["Compiled"]))]
        ),
        .package(
            url: "https://github.com/rule-codes/ietf-rfc-8259",
            branch: "main",
            traits: [.trait(name: "YAML", condition: .when(traits: ["Command"]))]
        ),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-5321", branch: "main"),
        .package(url: "https://github.com/rule-codes/json-schema", branch: "main"),
        .package(url: "https://github.com/rule-codes/version", branch: "main", traits: ["Parser"]),
        .package(
            url: "https://github.com/rule-codes/command",
            branch: "main",
            traits: [.trait(name: "Interface", condition: .when(traits: ["Compiled"]))]
        ),
        .package(
            url: "https://github.com/rule-codes/model-context-protocol",
            branch: "main",
            traits: [.trait(name: "Interface", condition: .when(traits: ["Compiled"]))]
        ),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/coder",
            branch: "main",
            traits: [
                .trait(name: "Macros", condition: .when(traits: ["Compiled"])),
                .trait(name: "Syntax", condition: .when(traits: ["Compiled"])),
            ]
        ),
        .package(
            url: "https://github.com/rule-codes/form",
            branch: "main",
            traits: [
                .trait(name: "IETF_RFC_9562", condition: .when(traits: ["Compiled"])),
                .trait(name: "IETF_RFC_4648", condition: .when(traits: ["Compiled"])),
                .trait(name: "JSON", condition: .when(traits: ["Compiled"])),
                .trait(name: "Macros", condition: .when(traits: ["Compiled"])),
                .trait(name: "Decimal", condition: .when(traits: ["Compiled"])),
                .trait(name: "Domain", condition: .when(traits: ["Compiled"])),
                .trait(name: "IETF_RFC_3339", condition: .when(traits: ["Compiled"])),
                .trait(name: "IETF_RFC_3986", condition: .when(traits: ["Compiled"])),
                .trait(name: "IETF_RFC_4291", condition: .when(traits: ["Compiled"])),
                .trait(name: "IETF_RFC_5646", condition: .when(traits: ["Compiled"])),
                .trait(name: "IETF_RFC_6570", condition: .when(traits: ["Compiled"])),
                .trait(name: "IETF_RFC_791", condition: .when(traits: ["Compiled"])),
                .trait(name: "ISO_4217", condition: .when(traits: ["Compiled"])),
                .trait(name: "XML", condition: .when(traits: ["Compiled"])),
            ]
        ),
        .package(
            url: "https://github.com/rule-codes/graphql",
            branch: "main",
            traits: [.trait(name: "Interface", condition: .when(traits: ["Compiled"]))]
        ),
        .package(url: "https://github.com/rule-codes/xml", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3987", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/gs1-general-specifications-standard",
            branch: "main",
            traits: [.trait(name: "Form", condition: .when(traits: ["Compiled"]))]
        ),
        .package(url: "https://github.com/rule-codes/w3c-soap", branch: "main"),
        .package(url: "https://github.com/rule-codes/w3c-wsdl", branch: "main"),
        .package(url: "https://github.com/rule-codes/w3c-xml-schema-1", branch: "main"),
        .package(url: "https://github.com/rule-codes/w3c-xml-schema-2", branch: "main"),
        .package(url: "https://github.com/rule-codes/http", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/http-router",
            branch: "main",
            traits: [
                .trait(name: "AmazonEventStream", condition: .when(traits: ["Compiled"])),
                .trait(name: "Arguments", condition: .when(traits: ["Compiled"])),
                .trait(name: "Either", condition: .when(traits: ["Compiled"])),
                .trait(name: "Form", condition: .when(traits: ["Compiled"])),
                .trait(name: "Interface", condition: .when(traits: ["Compiled"])),
                .trait(name: "JSON", condition: .when(traits: ["Compiled"])),
                .trait(name: "Multipart", condition: .when(traits: ["Compiled"])),
                .trait(name: "Stream", condition: .when(traits: ["Compiled"])),
                .trait(name: "XML", condition: .when(traits: ["Compiled"])),
            ]
        ),
        .package(url: "https://github.com/rule-codes/decimal", branch: "main"),
        .package(url: "https://github.com/rule-codes/domain", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/email",
            branch: "main",
            traits: [
                .trait(name: "Form", condition: .when(traits: ["Compiled"])),
                .trait(name: "JSON", condition: .when(traits: ["Compiled"])),
            ]
        ),
        .package(url: "https://github.com/rule-codes/ietf-rfc-10008", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3339", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-4291", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-4648", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-5646", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-6570", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-6750", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-791", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9110", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9562", branch: "main"),
        .package(url: "https://github.com/rule-codes/interface", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-4217", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/json",
            branch: "main",
            traits: [
                .trait(name: "IETF_RFC_4648", condition: .when(traits: ["Compiled"])),
                .trait(name: "IETF_RFC_9562", condition: .when(traits: ["Compiled"])),
                .trait(name: "Macros", condition: .when(traits: ["Compiled"])),
                .trait(name: "Decimal", condition: .when(traits: ["Compiled"])),
                .trait(name: "Domain", condition: .when(traits: ["Compiled"])),
                .trait(name: "IETF_RFC_3339", condition: .when(traits: ["Compiled"])),
                .trait(name: "IETF_RFC_3986", condition: .when(traits: ["Compiled"])),
                .trait(name: "IETF_RFC_4291", condition: .when(traits: ["Compiled"])),
                .trait(name: "IETF_RFC_5646", condition: .when(traits: ["Compiled"])),
                .trait(name: "IETF_RFC_6570", condition: .when(traits: ["Compiled"])),
                .trait(name: "IETF_RFC_791", condition: .when(traits: ["Compiled"])),
                .trait(name: "ISO_4217", condition: .when(traits: ["Compiled"])),
            ]
        ),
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
                .product(name: "Product Macro", package: "product"),
            ]
        ),
        .target(
            name: "OpenAPI Interface",
            dependencies: [
                .target(name: "OpenAPI"),
                .product(name: "GraphQL", package: "graphql"),
                .product(name: "Product Macro", package: "product"),
            ]
        ),
        .target(
            name: "OpenAPI WSDL",
            dependencies: [
                .target(name: "OpenAPI"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["WSDL"])),
                .product(name: "IETF RFC 3987", package: "ietf-rfc-3987", condition: .when(traits: ["WSDL"])),
                .product(name: "W3C WSDL", package: "w3c-wsdl", condition: .when(traits: ["WSDL"])),
                .product(name: "W3C XML Schema 1", package: "w3c-xml-schema-1", condition: .when(traits: ["WSDL"])),
                .product(name: "W3C XML Schema 2", package: "w3c-xml-schema-2", condition: .when(traits: ["WSDL"])),
            ]
        ),
        .target(
            name: "OpenAPI Interface Command",
            dependencies: [
                .target(name: "OpenAPI Interface"),
                .product(name: "GraphQL", package: "graphql", condition: .when(traits: ["Command"])),
                .target(name: "OpenAPI WSDL", condition: .when(traits: ["WSDL"])),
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
                .target(name: "OpenAPI Interface"),
                .product(name: "GraphQL", package: "graphql"),
                .target(name: "OpenAPI"),
                .product(name: "Byte", package: "byte"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
            ]
        ),
        .testTarget(
            name: "OpenAPI WSDL Tests",
            dependencies: [
                .target(name: "OpenAPI WSDL"),
                .target(name: "OpenAPI"),
                .product(name: "Byte", package: "byte"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
                .product(name: "IETF RFC 3987", package: "ietf-rfc-3987", condition: .when(traits: ["WSDL"])),
                .product(name: "W3C WSDL", package: "w3c-wsdl", condition: .when(traits: ["WSDL"])),
                .product(name: "W3C XML Schema 2", package: "w3c-xml-schema-2", condition: .when(traits: ["WSDL"])),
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
        .target(
            name: "Shop Types",
            dependencies: [
                .product(name: "Form XML", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Compiled"])),
                .product(name: "Form", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form Macros", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Interface", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 4648", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON Macros", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "Form IETF RFC 4648", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "XML", package: "xml", condition: .when(traits: ["Compiled"])),
                .product(name: "Decimal", package: "decimal", condition: .when(traits: ["Compiled"])),
                .product(name: "Domain", package: "domain", condition: .when(traits: ["Compiled"])),
                .product(name: "Email", package: "email", condition: .when(traits: ["Compiled"])),
                .product(name: "Email JSON", package: "email", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 3339", package: "ietf-rfc-3339", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 4291", package: "ietf-rfc-4291", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 5646", package: "ietf-rfc-5646", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 6570", package: "ietf-rfc-6570", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 791", package: "ietf-rfc-791", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 9562", package: "ietf-rfc-9562", condition: .when(traits: ["Compiled"])),
                .product(name: "ISO 4217", package: "iso-4217", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON Decimal", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON Domain", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 3339", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 3986", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 4291", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 5646", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 6570", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 791", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 9562", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON ISO 4217", package: "json", condition: .when(traits: ["Compiled"])),
            ],
            path: "Tests/Shop Types"
        ),
        .target(
            name: "Shop",
            dependencies: [
                .target(name: "Shop Types"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Compiled"])),
                .product(name: "Coder Macros", package: "coder", condition: .when(traits: ["Compiled"])),
                .product(name: "Form", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form Macros", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form JSON", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Form", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Interface", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router JSON", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Multipart", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Reply", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Stream", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router XML", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 10008", package: "ietf-rfc-10008", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Compiled"])),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Compiled"])),
                .product(name: "Form IETF RFC 4122", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 9562", package: "ietf-rfc-9562", condition: .when(traits: ["Compiled"])),
                .product(name: "Interface", package: "interface", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 9562", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON Macros", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "XML", package: "xml", condition: .when(traits: ["Compiled"])),
                .product(name: "Decimal", package: "decimal", condition: .when(traits: ["Compiled"])),
                .product(name: "Domain", package: "domain", condition: .when(traits: ["Compiled"])),
                .product(name: "Email", package: "email", condition: .when(traits: ["Compiled"])),
                .product(name: "Email JSON", package: "email", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 3339", package: "ietf-rfc-3339", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 4291", package: "ietf-rfc-4291", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 5646", package: "ietf-rfc-5646", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 6570", package: "ietf-rfc-6570", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 791", package: "ietf-rfc-791", condition: .when(traits: ["Compiled"])),
                .product(name: "ISO 4217", package: "iso-4217", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON Decimal", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON Domain", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 3339", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 3986", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 4291", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 4648", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 5646", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 6570", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 791", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON ISO 4217", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "Form Decimal", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form Domain", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form IETF RFC 3339", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form IETF RFC 3986", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form IETF RFC 4291", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form IETF RFC 4648", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form IETF RFC 5646", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form IETF RFC 6570", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form IETF RFC 791", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form ISO 4217", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Email Form", package: "email", condition: .when(traits: ["Compiled"])),
            ],
            path: "Tests/Shop"
        ),
        .target(
            name: "Shop Arguments",
            dependencies: [
                .target(name: "Shop"),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Compiled"])),
                .product(name: "Form", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form JSON", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Arguments", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 9562", package: "ietf-rfc-9562", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 9562", package: "json", condition: .when(traits: ["Compiled"])),
            ],
            path: "Tests/Shop Arguments"
        ),
        .testTarget(
            name: "Shop User Tests",
            dependencies: [
                .target(name: "Shop")
            ]
        ),
        .testTarget(
            name: "Shop Tests",
            dependencies: [
                .target(name: "OpenAPI Interface"),
                .target(name: "Shop"),
                .product(name: "Amazon Signature", package: "amazon-signature", condition: .when(traits: ["Compiled"])),
                .product(name: "Amazon Signature HTTP Client", package: "amazon-signature", condition: .when(traits: ["Compiled"])),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 6750", package: "ietf-rfc-6750", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Client", package: "http-client", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Client Interface", package: "http-client", condition: .when(traits: ["Compiled"])),
                .product(name: "Amazon Event Stream", package: "amazon-event-stream", condition: .when(traits: ["Compiled"])),
                .target(name: "Shop Arguments"),
                .product(name: "Command", package: "command", condition: .when(traits: ["Compiled"])),
                .product(name: "Command Interface", package: "command", condition: .when(traits: ["Compiled"])),
                .product(name: "Model Context Protocol Interface", package: "model-context-protocol", condition: .when(traits: ["Compiled"])),
                .product(name: "Model Context Protocol Server", package: "model-context-protocol", condition: .when(traits: ["Compiled"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Compiled"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Compiled"])),
                .product(name: "Form", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Interface", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Multipart", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Reply", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Stream", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router XML", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 6750", package: "ietf-rfc-6750", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Compiled"])),
            ]
        ),
        .target(
            name: "Word Types",
            dependencies: [
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Compiled"])),
                .product(name: "Form IETF RFC 4122", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 9562", package: "ietf-rfc-9562", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 9562", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "Form", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form Macros", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Interface", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 4648", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON Macros", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "Form IETF RFC 4648", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "XML", package: "xml", condition: .when(traits: ["Compiled"])),
            ],
            path: "Tests/Word Types"
        ),
        .target(
            name: "Word",
            dependencies: [
                .target(name: "Word Types"),
                .product(name: "Coder Macros", package: "coder", condition: .when(traits: ["Compiled"])),
                .product(name: "Form", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form Macros", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Form", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Interface", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router JSON", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Multipart", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Reply", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router XML", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Compiled"])),
                .product(name: "Interface", package: "interface", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON Macros", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "XML", package: "xml", condition: .when(traits: ["Compiled"])),
            ],
            path: "Tests/Word"
        ),
        .testTarget(
            name: "Word Tests",
            dependencies: [
                .target(name: "OpenAPI Interface"),
                .target(name: "Word"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Compiled"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Compiled"])),
                .product(name: "Form", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Interface", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Reply", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Compiled"])),
            ]
        ),
        .target(
            name: "Library Types",
            dependencies: [
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Compiled"])),
                .product(name: "Coder Macros", package: "coder", condition: .when(traits: ["Compiled"])),
                .product(name: "GraphQL Interface", package: "graphql", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Interface", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 3339", package: "ietf-rfc-3339", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 3339", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON Macros", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "Decimal", package: "decimal", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON Decimal", package: "json", condition: .when(traits: ["Compiled"])),
            ],
            path: "Tests/Library Types"
        ),
        .target(
            name: "Library",
            dependencies: [
                .target(name: "Library Types"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Compiled"])),
                .product(name: "Coder Macros", package: "coder", condition: .when(traits: ["Compiled"])),
                .product(name: "GraphQL Interface", package: "graphql", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Interface", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router JSON", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 3339", package: "ietf-rfc-3339", condition: .when(traits: ["Compiled"])),
                .product(name: "Interface", package: "interface", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON IETF RFC 3339", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON Macros", package: "json", condition: .when(traits: ["Compiled"])),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Compiled"])),
            ],
            path: "Tests/Library"
        ),
        .testTarget(
            name: "Library User Tests",
            dependencies: [
                .target(name: "Library")
            ]
        ),
        .testTarget(
            name: "Library Tests",
            dependencies: [
                .target(name: "OpenAPI Interface"),
                .target(name: "Library"),
                .product(name: "GraphQL", package: "graphql"),
                .product(name: "GraphQL Interface", package: "graphql", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Compiled"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Interface", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Compiled"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Compiled"])),
            ]
        ),
        .target(
            name: "Depot Types",
            dependencies: [
                .product(name: "Form XML", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Compiled"])),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Compiled"])),
                .product(name: "Decimal", package: "decimal", condition: .when(traits: ["Compiled"])),
                .product(name: "Form", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form Decimal", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form IETF RFC 3339", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form IETF RFC 3986", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "GS1 General Specifications Standard", package: "gs1-general-specifications-standard", condition: .when(traits: ["Compiled"])),
                .product(name: "GS1 General Specifications Standard Form", package: "gs1-general-specifications-standard", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Interface", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 3339", package: "ietf-rfc-3339", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Compiled"])),
                .product(name: "W3C SOAP", package: "w3c-soap", condition: .when(traits: ["Compiled"])),
                .product(name: "XML", package: "xml", condition: .when(traits: ["Compiled"])),
            ],
            path: "Tests/Depot Types"
        ),
        .target(
            name: "Depot",
            dependencies: [
                .product(name: "Form XML", package: "form", condition: .when(traits: ["Compiled"])),
                .target(name: "Depot Types"),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Compiled"])),
                .product(name: "Coder Macros", package: "coder", condition: .when(traits: ["Compiled"])),
                .product(name: "Form", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "Form Macros", package: "form", condition: .when(traits: ["Compiled"])),
                .product(name: "GS1 General Specifications Standard", package: "gs1-general-specifications-standard", condition: .when(traits: ["Compiled"])),
                .product(name: "GS1 General Specifications Standard Form", package: "gs1-general-specifications-standard", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Form", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Interface", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Reply", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router XML", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Compiled"])),
                .product(name: "Interface", package: "interface", condition: .when(traits: ["Compiled"])),
                .product(name: "W3C SOAP", package: "w3c-soap", condition: .when(traits: ["Compiled"])),
                .product(name: "XML", package: "xml", condition: .when(traits: ["Compiled"])),
            ],
            path: "Tests/Depot"
        ),
        .testTarget(
            name: "Depot Tests",
            dependencies: [
                .target(name: "OpenAPI Interface"),
                .target(name: "OpenAPI WSDL", condition: .when(traits: ["WSDL"])),
                .target(name: "Depot"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Compiled"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "HTTP Router Interface", package: "http-router", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Compiled"])),
                .product(name: "W3C SOAP", package: "w3c-soap", condition: .when(traits: ["Compiled"])),
                .product(name: "XML", package: "xml", condition: .when(traits: ["Compiled"])),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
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
