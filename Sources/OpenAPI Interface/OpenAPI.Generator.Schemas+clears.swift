import JSON_Schema

extension OpenAPI.Generator.Schemas {

    mutating func encoding(of schema: JSON_Schema, as media: String) throws(OpenAPI.Error) -> OpenAPI.Generator.Encoding {
        guard Self.isPatch(media), try clears(schema) else { return .json }
        return .patch
    }

    mutating func clears(_ schema: JSON_Schema) throws(OpenAPI.Error) -> Bool {
        var visited: Set<IETF.RFC.`3986`.URI> = []
        var waiting = [schema]
        while let next = waiting.popLast() {
            if let target = Self.reference(next), !visited.insert(target).inserted { continue }
            let shape = try shape(next)
            for held in shape.properties.map(\.element) + [shape.additional].compactMap(\.self) {
                if try nullable(held) { return true }
                waiting.append(held)
            }
            waiting += shape.groups.joined()
        }
        return false
    }

    static func isPatch(_ media: String) -> Bool { OpenAPI.Generator.Raw.essence(media) == "application/merge-patch+json" }
}
