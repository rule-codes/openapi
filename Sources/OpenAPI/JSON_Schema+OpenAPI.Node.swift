extension JSON_Schema: OpenAPI.Node {

    package init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        do throws(JSON_Schema.Error) {
            try self.init(Self.current(value))
        } catch {
            throw .schema(error, at: location)
        }
    }

    var json: IETF.RFC.`8259`.Value { value }

    private static func current(_ value: IETF.RFC.`8259`.Value) -> IETF.RFC.`8259`.Value {
        guard case .object(var object) = value else { return value }
        for (bound, exclusive) in [("minimum", "exclusiveMinimum"), ("maximum", "exclusiveMaximum")] {
            guard let flag = object[exclusive]?.bool else { continue }
            object[exclusive] = flag ? object[bound] : nil
            if flag { object[bound] = nil }
        }
        return .object(
            IETF.RFC.`8259`.Object(
                object.map { member in
                    switch member.key {
                    case "properties", "patternProperties", "$defs":
                        guard case .object(let named) = member.value else { return member }
                        return (member.key, .object(IETF.RFC.`8259`.Object(named.map { ($0.key, current($0.value)) })))

                    case "items", "additionalProperties", "allOf", "anyOf", "oneOf", "not":
                        guard case .array(let elements) = member.value else { return (member.key, current(member.value)) }
                        return (member.key, .array(IETF.RFC.`8259`.Array(elements.map(current))))

                    default:
                        return member
                    }
                }
            )
        )
    }
}
