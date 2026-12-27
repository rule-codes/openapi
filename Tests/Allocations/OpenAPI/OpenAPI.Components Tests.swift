#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_3986
    import OpenAPI
    import Testing

    extension Allocations {
        @Test
        func `OpenAPI.Components.name(of:in:) reads the name of a component`() {
            // CEILING: the table of kinds, the prefix of the kind, the pointer to the name, and its array of tokens.
            let target = IETF.RFC.`3986`.URI(unchecked: "#/components/schemas/Order")
            Self.record("OpenAPI.Components.name(of:in:)", expected: 4) {
                Benchmark.consume(OpenAPI.Components.name(of: target, in: \.schemas))
            }
        }
    }
#endif
