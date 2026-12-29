#if WSDL
    import IETF_RFC_3987
    import OpenAPI
    import W3C_WSDL
    import W3C_XML_Schema_2

    extension OpenAPI.WSDL {

        struct Writer {

            let endpoint: Endpoint

            private var schemas: Schemas

            private let parameters: [IETF.RFC.`8259`.Value]

            private let omitted: Set<String>

            private var heard: Set<String> = []

            private var paths = Object()

            private var faults = Fields()

            private var fault: String?

            private var left: [Unread] = []

            init(_ endpoint: Endpoint, _ schemas: Schemas, _ parameters: [IETF.RFC.`8259`.Value], omitted: Set<String>) {
                self.endpoint = endpoint
                self.schemas = schemas
                self.parameters = parameters
                self.omitted = omitted
            }
        }
    }

    extension OpenAPI.WSDL.Writer {

        typealias Object = IETF.RFC.`8259`.Object
        typealias QName = W3C.XML.Schema.`2`.QName
        typealias Reason = OpenAPI.WSDL.Unread.Reason

        private enum Payload {
            case schema(Object)
            case empty
            case unread(Reason)
        }

        var unread: [OpenAPI.WSDL.Unread] { left + schemas.unread }

        mutating func write() throws(OpenAPI.WSDL.Error) {
            var seen: Set<String> = []
            let named = Dictionary(endpoint.portType.operations.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
            for operation in endpoint.binding.operations {
                guard seen.insert(operation.name).inserted else {
                    left.append(.init(operation.name, .overloaded))
                    continue
                }
                guard let stated = named[operation.name] else {
                    throw .unresolved(QName(namespace: endpoint.binding.portType.namespace, local: operation.name))
                }
                try write(operation, stated)
            }
            if !faults.isEmpty {
                let name = schemas.free("FaultDetail")
                schemas.add(faults.object, named: name)
                fault = name
            }
            if let name = omitted.subtracting(heard).min() { throw .header(name) }
            try schemas.finish()
        }

        private mutating func write(
            _ operation: W3C.WSDL.Binding.Operation,
            _ stated: W3C.WSDL.PortType.Operation
        ) throws(OpenAPI.WSDL.Error) {
            guard let input = stated.input, !stated.isNotification else {
                left.append(.init(operation.name, .notification))
                return
            }
            let isProcedural = endpoint.style(of: operation) == .rpc
            var request: Object
            switch try payload(input.message, operation.input, isProcedural ? operation.name : nil) {
            case .schema(let schema): request = marked(schema, "body")
            case .empty: request = marked(OpenAPI.WSDL.Fields().object, "content")

            case .unread(let reason):
                left.append(.init(operation.name, reason))
                return
            }
            request = try enveloped(request, operation.input.headers)
            var reply: Object?
            if let output = stated.output {
                switch try payload(output.message, operation.output, isProcedural ? operation.name + "Response" : nil) {
                case .schema(let schema): reply = marked(schema, "body")
                case .empty: break

                case .unread(let reason):
                    left.append(.init(operation.name, reason))
                    return
                }
            }
            if reply?["additionalProperties"] != nil { reply = nil }
            for header in operation.output.headers {
                if let element = try element(of: header), isOmitted(element.local) { continue }
                left.append(.init(operation.name, .replyHeader(header.part)))
            }
            for fault in stated.faults { try add(fault) }
            var written = Object()
            written["operationId"] = .string(operation.name)
            written["x-soap"] = ["version": .string(endpoint.edition), "action": .string(operation.action ?? "")]
            if !parameters.isEmpty { written["parameters"] = .array(.init(parameters.map { Self.filled($0, operation.name) })) }
            written["requestBody"] = ["required": true, "content": .object(content(request))]
            var response: Object = ["description": ""]
            if let reply { response["content"] = .object(content(reply)) }
            written["responses"] = ["200": .object(response)]
            paths["/\(query)#\(operation.name)"] = ["post": .object(written)]
        }

        private static func filled(_ value: IETF.RFC.`8259`.Value, _ operation: String) -> IETF.RFC.`8259`.Value {
            if let text = value.string { return .string(text.split(separator: "{operation}", omittingEmptySubsequences: false).joined(separator: operation)) }
            guard let object = value.object else { return value }
            return .object(Object(object.map { (key: $0.key, value: filled($0.value, operation)) }))
        }

        private func content(_ schema: Object) -> Object {
            var content = Object()
            content[endpoint.media] = ["schema": .object(schema)]
            return content
        }

        private func marked(_ schema: Object, _ part: String) -> Object {
            var schema = schema
            var markup = schema["xml"]?.object ?? Object()
            if markup["name"] == nil { markup["name"] = "Body" }
            markup["x-soap"] = ["version": .string(endpoint.edition), "part": .string(part)]
            schema["xml"] = .object(markup)
            return schema
        }

        private func message(_ name: QName) throws(OpenAPI.WSDL.Error) -> W3C.WSDL.Message {
            guard let message = schemas.index.messages[name] else { throw .unresolved(name) }
            return message
        }

        private mutating func payload(
            _ name: QName,
            _ binding: W3C.WSDL.Binding.Direction,
            _ wrapper: String?
        ) throws(OpenAPI.WSDL.Error) -> Payload {
            guard binding.use == .literal else { return .unread(.encoded) }
            let headed = Set(binding.headers.filter { $0.message == name }.map(\.part))
            let parts = try message(name).parts.filter { part in binding.parts?.contains(part.name) ?? !headed.contains(part.name) }
            guard let wrapper else {
                guard let part = parts.first else { return .empty }
                guard parts.count == 1, case .element(let element) = part.content else { return .unread(.parts) }
                guard !schemas.isEmpty(element) else { return .schema(schemas.rooted(OpenAPI.WSDL.Fields().object, element)) }
                return .schema(schemas.rooted(try schemas.element(element), element))
            }
            var fields = OpenAPI.WSDL.Fields()
            for part in parts {
                guard case .type(let type) = part.content else { return .unread(.parts) }
                fields.add(part.name, try schemas.type(type), isRequired: true)
            }
            return .schema(schemas.rooted(fields.object, QName(namespace: binding.namespace, local: wrapper)))
        }

        private mutating func enveloped(
            _ body: Object,
            _ headers: [W3C.WSDL.Binding.Header]
        ) throws(OpenAPI.WSDL.Error) -> Object {
            var fields = OpenAPI.WSDL.Fields()
            for header in headers {
                guard let element = try element(of: header), !isOmitted(element.local) else { continue }
                fields.add(element.local, marked(schemas.rooted(try schemas.element(element), element), "header"), isRequired: false)
            }
            guard !fields.isEmpty else { return body }
            fields.add("body", body, isRequired: true)
            return marked(fields.object, "envelope")
        }

        private func element(of header: W3C.WSDL.Binding.Header) throws(OpenAPI.WSDL.Error) -> QName? {
            guard let part = try message(header.message).parts.first(where: { $0.name == header.part }) else { throw .unresolved(header.message) }
            return if case .element(let element) = part.content { element } else { nil }
        }

        private mutating func isOmitted(_ name: String) -> Bool {
            guard omitted.contains(name) else { return false }
            heard.insert(name)
            return true
        }

        private mutating func add(_ fault: W3C.WSDL.PortType.Direction) throws(OpenAPI.WSDL.Error) {
            for part in try message(fault.message).parts {
                guard case .element(let element) = part.content, !faults.holds(element.local) else { continue }
                faults.add(element.local, schemas.rooted(try schemas.element(element), element), isRequired: false)
            }
        }

        private var query: String {
            guard let address = endpoint.address, let start = address.firstIndex(of: "?") else { return "" }
            return String(address[start...])
        }

        var value: IETF.RFC.`8259`.Value {
            var root = Object()
            root["openapi"] = "3.1.0"
            root["info"] = ["title": .string(endpoint.service), "version": "1.0"]
            if let address = endpoint.address {
                root["servers"] = [["url": .string(String(address.prefix { $0 != "?" })), "x-name": "origin"]]
            }
            root["paths"] = .object(paths)
            root["components"] = ["schemas": .object(schemas.written)]
            var soap: Object = ["version": .string(endpoint.edition)]
            if let fault { soap["fault"] = .string(fault) }
            root["x-soap"] = .object(soap)
            return .object(root)
        }
    }
#endif
