#if WSDL
    import OpenAPI
    import W3C_WSDL
    import W3C_XML_Schema_2

    extension OpenAPI.WSDL {

        struct Endpoint {

            let service: String

            let address: String?

            let soap: W3C.WSDL.Binding.SOAP

            let binding: W3C.WSDL.Binding

            let portType: W3C.WSDL.PortType
        }
    }

    extension OpenAPI.WSDL.Endpoint {

        init(_ index: OpenAPI.WSDL.Index, service name: String?, port: String?) throws(OpenAPI.WSDL.Error) {
            let services = index.services.filter { name == nil || $0.name == name }
            guard services.count == 1, let service = services.first else { throw .service(name, among: index.services.map(\.name)) }
            var found: [(port: W3C.WSDL.Service.Port, binding: W3C.WSDL.Binding, soap: W3C.WSDL.Binding.SOAP)] = []
            for candidate in service.ports {
                guard let binding = index.bindings[candidate.binding] else { throw .unresolved(candidate.binding) }
                if let soap = binding.soap { found.append((candidate, binding, soap)) }
            }
            let named = found.filter { port == nil || $0.port.name == port }
            let earliest = named.filter { $0.soap.version == .v1_1 }
            let isSame = Set(named.map(\.binding.portType)).count == 1
            guard named.count == 1 || port == nil && isSame, let chosen = earliest.first ?? named.first else {
                throw .port(port, among: found.map(\.port.name))
            }
            guard let portType = index.portTypes[chosen.binding.portType] else { throw .unresolved(chosen.binding.portType) }
            self.init(
                service: service.name,
                address: chosen.port.address,
                soap: chosen.soap,
                binding: chosen.binding,
                portType: portType
            )
        }

        var isProcedural: Bool { binding.operations.contains { style(of: $0) == .rpc } }

        func style(of operation: W3C.WSDL.Binding.Operation) -> W3C.WSDL.Binding.SOAP.Style { operation.style ?? soap.style }

        var edition: String { soap.version == .v1_1 ? "1.1" : "1.2" }

        var media: String { soap.version == .v1_1 ? "text/xml" : "application/soap+xml" }
    }
#endif
