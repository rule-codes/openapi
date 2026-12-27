#if WSDL
    public import Byte
    import OpenAPI
    public import W3C_WSDL
    import W3C_XML_Schema_1

    extension OpenAPI.WSDL {

        public static func documents<Failure: Swift.Error>(
            at path: String,
            reading read: (String) throws(Failure) -> [Byte],
            failing fail: (String, any Swift.Error) -> Failure
        ) throws(Failure) -> [W3C.WSDL.Document] {
            var documents: [W3C.WSDL.Document] = []
            var seen: Set<String> = [path]
            var waiting = [path][...]
            while let next = waiting.popFirst() {
                let bytes = try read(next)
                let document: W3C.WSDL.Document
                do throws(W3C.WSDL.Error) {
                    document = try W3C.WSDL.Document(bytes)
                } catch {
                    throw fail(next, error)
                }
                documents.append(document)
                let locations = document.imports.map(\.location) + document.schemas.flatMap { $0.imports.compactMap(\.location) }
                for location in locations {
                    guard let place = place(of: location, beside: next), seen.insert(place).inserted else { continue }
                    waiting.append(place)
                }
            }
            return documents
        }

        private static func place(of location: String, beside path: String) -> String? {
            guard !location.contains("://") else { return nil }
            var folders = path.split(separator: "/", omittingEmptySubsequences: false).dropLast()
            for part in location.split(separator: "/") where part != "." {
                if part == "..", let last = folders.last, last != ".." { folders.removeLast() } else { folders.append(part) }
            }
            return folders.joined(separator: "/")
        }
    }
#endif
