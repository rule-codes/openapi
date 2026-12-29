extension OpenAPI.Generator.Profile {

    func deprecated(_ value: IETF.RFC.`8259`.Value) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        let place = JSON_Schema.Location(["components", "schemas"])
        guard var object = value.object, var components = object["components"]?.object, var schemas = components["schemas"]?.object else {
            throw .missing("schemas", at: JSON_Schema.Location(["components"]))
        }
        for (name, reasons) in deprecations {
            guard var schema = schemas[name]?.object else { throw .missing(name, at: place) }
            for (word, reason) in reasons {
                guard Self.mark(word, deprecated: reason, in: &schema) else { throw .missing(word, at: place.appending(name)) }
            }
            schemas[name] = .object(schema)
        }
        components["schemas"] = .object(schemas)
        object["components"] = .object(components)
        return .object(object)
    }

    private static func mark(_ word: String, deprecated reason: String, in schema: inout IETF.RFC.`8259`.Object) -> Bool {
        if var properties = schema["properties"]?.object, var property = properties[word]?.object {
            property["x-deprecated"] = .string(reason)
            properties[word] = .object(property)
            schema["properties"] = .object(properties)
            return true
        }
        if schema["enum"]?.array?.contains(.string(word)) == true {
            var reasons = schema["x-deprecated"]?.object ?? [:]
            reasons[word] = .string(reason)
            schema["x-deprecated"] = .object(reasons)
            return true
        }
        guard let parts = schema["allOf"]?.array else { return false }
        var isMarked = false
        var written = IETF.RFC.`8259`.Array()
        for part in parts {
            guard !isMarked, var object = part.object else {
                written.append(part)
                continue
            }
            isMarked = mark(word, deprecated: reason, in: &object)
            written.append(.object(object))
        }
        schema["allOf"] = .array(written)
        return isMarked
    }
}
