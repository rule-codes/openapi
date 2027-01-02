#if Compiled
    import Benchmark
    import File_System
    import Form
    import HTTP
    import HTTP_Router
    import HTTP_Router_Form
    import HTTP_Router_Interface
    import IETF_RFC_9110
    import IETF_RFC_9562
    import Interface
    import Shop
    import Shop_Types
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable import OpenAPI_Interface

    #if os(macOS)
        import Apple_Darwin
        import Apple_Darwin_Memory
    #else
        import Linux_Kernel
        import Linux_Kernel_Memory_Standard
    #endif

    @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
    struct ShopKinds: ShopKinds.Interface, Sendable {
        protocol Interface {
            func plain(orderId: String) async throws(Shop.Failure)
            func origin(orderId: String) async throws(Shop.Failure)
            func pair(orderId: String) async throws(Shop.Failure)
            func reserved(path: String) async throws(Shop.Failure)
            func ended(path: String) async throws(Shop.Failure)
            func form(id: IETF.RFC.`9562`.UUID) async throws(Shop.Failure)
            func fixed(orderId: String) async throws(Shop.Failure)
            func deep(orderId: String, lineId: String, noteId: String) async throws(Shop.Failure)
        }
    }

    extension ShopKinds: HTTP.Interface {}

    extension ShopKinds.Plain: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        static var route: HTTP.Route<Input> {
            .get
            "v1/orders"
            \.orderId
        }
    }

    extension ShopKinds.Origin: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        static var route: HTTP.Route<Input> {
            .get
            "v1/orders"
            \.orderId
            HTTP.Target.Origin("https://uploads.shop.example.com")
        }
    }

    extension ShopKinds.Pair: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        static var route: HTTP.Route<Input> {
            .get
            "v1/orders"
            \.orderId
            HTTP.Query.Pair("a name above fifteen bytes", "a value above fifteen bytes")
        }
    }

    extension ShopKinds.Reserved: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        static var route: HTTP.Route<Input> {
            .get
            "v1/orders"
            HTTP.Segments.Reserved<String>()
        }
    }

    extension ShopKinds.Ended: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        static var route: HTTP.Route<Input> {
            .get
            "v1/orders"
            HTTP.Segments.Reserved<String>(following: 1, ending: ":generateSomeContent")
            "progress"
        }
    }

    extension ShopKinds.Form: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        static var route: HTTP.Route<Input> {
            .get
            "v1/orders"
            HTTP.Segment.form(IETF.RFC.`9562`.UUID.self)
        }
    }

    extension ShopKinds.Fixed: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        static var route: HTTP.Route<Input> {
            .get
            "v1/orders"
            \.orderId
            HTTP.Header.Exact<HTTP.Router.Request>(.init(unchecked: "x-shop-version-number"), .init(unchecked: "2026-12-26-a-long-value"))
            HTTP.Header.Exact<HTTP.Router.Request>(.accept, .init(unchecked: "application/x-ndjson"))
        }
    }

    extension ShopKinds.Deep: HTTP.Acknowledged {
        @HTTP.Route<Input>.Builder
        static var route: HTTP.Route<Input> {
            .get
            "v1/organizations/shops/orders"
            \.orderId
            HTTP.Segment.Value<String>(after: "lines")
            "drafts/notes"
            \.noteId
            "sources"
            HTTP.Segment("")
        }
    }

    @Suite(.optimized)
    struct `Shop Kinds Tests` {

        static func count(_ body: () -> Void) -> UInt {
            #if os(macOS)
                Apple.Darwin.Memory.Allocation.Count.measure(body).calls.rawValue
            #else
                Linux.Kernel.Memory.Allocation.Count.measure(body).calls.rawValue
            #endif
        }

        static func made(_ body: () -> Void) -> UInt {
            body()
            let idle = count {}
            return count(body) - idle
        }

        @Test
        func `a route of each kind makes as many allocations as the generator writes for it`() throws {
            let text = try #require(try `Shop Tests`.text("Shop Tests/Shop Kinds Tests.swift"))
            let source = text.split(separator: "\n", omittingEmptySubsequences: false).map { $0.hasPrefix("    ") ? $0.dropFirst(4) : $0 }.joined(separator: "\n")
            let counted = OpenAPI.Generator.Output.counted([.init(name: "Shop", files: ["Contracts": source])])
            let written = try #require(counted.first?.files["Routes Tests"])
            let measured: KeyValuePairs = [
                "Plain": Self.made { Benchmark.consume(ShopKinds.Plain.route) }, "Origin": Self.made { Benchmark.consume(ShopKinds.Origin.route) },
                "Pair": Self.made { Benchmark.consume(ShopKinds.Pair.route) }, "Reserved": Self.made { Benchmark.consume(ShopKinds.Reserved.route) },
                "Ended": Self.made { Benchmark.consume(ShopKinds.Ended.route) }, "Form": Self.made { Benchmark.consume(ShopKinds.Form.route) },
                "Fixed": Self.made { Benchmark.consume(ShopKinds.Fixed.route) }, "Deep": Self.made { Benchmark.consume(ShopKinds.Deep.route) },
            ]
            for (kind, count) in measured {
                #expect(written.contains("Self.record(\"ShopKinds.\(kind).route\", expected: \(count))"), "\(kind) makes \(count) allocations: \(written)")
            }
        }

        @Test
        func `a joined list of another module parses and serializes with as many allocations as the generator writes`() throws {
            let text = try #require(try `Shop Tests`.text("Shop/Generated/Shop.Joined.swift"))
            let source = text.split(separator: "\n", omittingEmptySubsequences: false).map { $0.hasPrefix("    ") ? $0.dropFirst(4) : $0 }.joined(separator: "\n")
            let counted = OpenAPI.Generator.Output.counted([.init(name: "Shop", files: ["Joined": source])])
            let written = try #require(counted.first?.files["Routes Tests"])
            var node = Form.Node.value("1,2")
            var buffer = Form.Node.empty
            let joined: Shop.Joined<Int64> = [1, 2]
            let measured: KeyValuePairs = [
                "parse(_:)": Self.made { do { Benchmark.consume(try Shop.Joined<Int64>.fields.parse(&node)) } catch {} },
                "serialize(_:into:)": Self.made { do { Benchmark.consume(try Shop.Joined<Int64>.fields.serialize(joined, into: &buffer)) } catch {} },
            ]
            for (call, count) in measured {
                #expect(written.contains("Self.record(\"Shop.Joined.Fields.\(call)\", expected: \(count))"), "\(call) makes \(count) allocations: \(written)")
            }
        }
    }
#endif
