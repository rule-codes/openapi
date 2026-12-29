#if WSDL
    public import OpenAPI
    public import W3C_XML_Schema_2

    extension OpenAPI.WSDL {

        public enum Error: Swift.Error, Hashable {

            case service(String?, among: [String])

            case port(String?, among: [String])

            case unresolved(W3C.XML.Schema.`2`.QName)

            case format(String)

            case header(String)
        }
    }

    extension OpenAPI.WSDL.Error: CustomStringConvertible {

        public var description: String {
            switch self {
            case .service(let name, let names): Self.chosen("service", name, names)
            case .port(let name, let names): Self.chosen("SOAP port", name, names)
            case .unresolved(let name): "\(name) is named, but no document that was read declares it"
            case .format(let type): "the profile gives \(type) a format, but no simple type has that name"
            case .header(let name): "the profile leaves out the header \(name), but no operation has it"
            }
        }

        private static func chosen(_ kind: String, _ name: String?, _ names: [String]) -> String {
            let given = name.map { "there is no \(kind) \($0)" } ?? "the profile has to name one \(kind)"
            return given + (names.isEmpty ? "; the description has none" : "; the description has " + names.joined(separator: ", "))
        }
    }
#endif
