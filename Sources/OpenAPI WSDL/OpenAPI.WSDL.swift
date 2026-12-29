#if WSDL
    public import OpenAPI
    public import W3C_WSDL

    extension OpenAPI {

        public struct WSDL: Sendable, Hashable {

            public var value: IETF.RFC.`8259`.Value

            public var unread: [Unread]
        }
    }

    extension OpenAPI.WSDL {

        public init(
            _ documents: [W3C.WSDL.Document],
            service: String? = nil,
            port: String? = nil,
            formats: OpenAPI.Map<String> = [:],
            parameters: [IETF.RFC.`8259`.Value] = [],
            omitted: [String] = []
        ) throws(OpenAPI.WSDL.Error) {
            let index = OpenAPI.WSDL.Index(documents)
            let endpoint = try OpenAPI.WSDL.Endpoint(index, service: service, port: port)
            var writer = OpenAPI.WSDL.Writer(endpoint, OpenAPI.WSDL.Schemas(index, formats: formats, calls: endpoint.isProcedural), parameters, omitted: Set(omitted))
            try writer.write()
            self.init(value: writer.value, unread: writer.unread)
        }
    }
#endif
