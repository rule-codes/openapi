extension OpenAPI.Generator.Profile {

    func named(_ value: IETF.RFC.`8259`.Value) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        var unmet = (parameters: Set((parameters?.object ?? [:]).map(\.key)), headers: Set((headers?.object ?? [:]).map(\.key)))
        guard var object = value.object else { return value }
        for section in ["paths", "x-ms-paths"] {
            guard var items = object[section]?.object else { continue }
            for path in items.map(\.key) {
                guard var item = items[path]?.object else { continue }
                item["parameters"] = try asked(item["parameters"], &unmet.parameters)
                for method in OpenAPI.Method.allCases.map(\.rawValue) {
                    guard var operation = item[method]?.object else { continue }
                    operation["parameters"] = try asked(operation["parameters"], &unmet.parameters)
                    operation["responses"] = try answered(operation["responses"], &unmet.headers)
                    item[method] = .object(operation)
                }
                items[path] = .object(item)
            }
            object[section] = .object(items)
        }
        if let name = unmet.parameters.min() { throw .missing(name, at: JSON_Schema.Location(["parameters"])) }
        if let name = unmet.headers.min() { throw .missing(name, at: JSON_Schema.Location(["headers"])) }
        return .object(object)
    }

    private func asked(
        _ value: IETF.RFC.`8259`.Value?,
        _ unmet: inout Set<String>
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value? {
        guard let entries = parameters?.object, let held = value?.array else { return value }
        var kept = IETF.RFC.`8259`.Array()
        for parameter in held {
            guard let name = parameter.object?["name"]?.string, let entry = entries[name] else {
                kept.append(parameter)
                continue
            }
            unmet.remove(name)
            if !entry.isNull { kept.append(try Self.corrected(parameter, by: entry, at: JSON_Schema.Location(["parameters", name]))) }
        }
        return .array(kept)
    }

    private func answered(
        _ value: IETF.RFC.`8259`.Value?,
        _ unmet: inout Set<String>
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value? {
        guard let entries = headers?.object, var responses = value?.object else { return value }
        for status in responses.map(\.key) {
            guard var response = responses[status]?.object, let held = response["headers"]?.object else { continue }
            var kept = IETF.RFC.`8259`.Object()
            for header in held {
                guard let entry = entries[header.key] else {
                    kept[header.key] = header.value
                    continue
                }
                unmet.remove(header.key)
                guard !entry.isNull else { continue }
                let changed = try Self.corrected(header.value, by: entry, at: JSON_Schema.Location(["headers", header.key]))
                guard var header = changed.object, let name = header["name"]?.string else {
                    kept[header.key] = changed
                    continue
                }
                header["name"] = .none
                kept[name] = .object(header)
            }
            response["headers"] = .object(kept)
            responses[status] = .object(response)
        }
        return .object(responses)
    }
}
