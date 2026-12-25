extension OpenAPI.Generator.Profile {

    public func description(
        _ first: IETF.RFC.`8259`.Value,
        with others: [IETF.RFC.`8259`.Value] = []
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        var described = first
        for other in others {
            described = try Self.joined(described, other, at: JSON_Schema.Location(), depth: 0)
        }
        guard let corrections else { return described }
        return Self.corrected(described, by: corrections)
    }

    private static func joined(
        _ first: IETF.RFC.`8259`.Value,
        _ other: IETF.RFC.`8259`.Value,
        at location: JSON_Schema.Location,
        depth: Int
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        guard var object = first.object, let added = other.object else {
            guard first == other else { throw .unexpected(other, at: location) }
            return first
        }
        for member in added {
            let place = location.appending(member.key)
            let descends =
                depth == 0 ? member.key == "paths" || member.key == "components" : depth == 1 && location.description.hasSuffix("components")
            guard depth > 0 || descends else { continue }
            guard let held = object[member.key] else {
                object[member.key] = member.value
                continue
            }
            if descends {
                object[member.key] = try joined(held, member.value, at: place, depth: depth + 1)
            } else {
                guard held == member.value else { throw .unexpected(member.value, at: place) }
            }
        }
        return .object(object)
    }

    private static func corrected(
        _ value: IETF.RFC.`8259`.Value,
        by correction: IETF.RFC.`8259`.Value
    ) -> IETF.RFC.`8259`.Value {
        guard let members = correction.object else { return correction }
        var object = value.object ?? IETF.RFC.`8259`.Object()
        for member in members {
            if member.value.isNull {
                object[member.key] = .none
            } else {
                object[member.key] = corrected(object[member.key] ?? .null, by: member.value)
            }
        }
        return .object(object)
    }
}
