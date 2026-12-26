extension OpenAPI.Generator {

    struct Offer {

        let operation: String

        let type: String

        let members: [Member]

        let reason: Reason?
    }
}

extension OpenAPI.Generator.Offer {

    typealias Name = OpenAPI.Generator.Name

    var isOffered: Bool { reason == nil }

    init(
        _ call: OpenAPI.Generator.Call,
        of type: String,
        in space: String,
        body: OpenAPI.Generator.Body,
        answer: OpenAPI.Generator.Answer
    ) {
        var members = zip(call.route.variables, call.parameters).map { name, parameter in
            let isOwn = parameter.type.hasPrefix("\(space).")
            return Member(key: name, type: parameter.type, coder: isOwn ? "Form.JSON(\(parameter.type).fields)" : "\(parameter.type).coder", isOptional: false)
        }
        var keys = Set(call.route.variables)
        var reason: Reason? = call.stream != nil ? .streams : answer.coder?.isJSON == false ? .answersOtherwise : nil
        for input in call.inputs {
            let coder: String
            switch input.label {
            case "query": coder = "Form.JSON(\(input.type).fields)"
            case "headers": coder = "HTTP.Header.Arguments(\(input.type).self)"

            default:
                switch Self.coder(body, input.type) {
                case .success(let text): coder = text

                case .failure(let cause):
                    reason = reason ?? cause
                    continue
                }
            }
            let isOptional = input.fields?.allSatisfy { $0.declaration.contains(" = ") } == true
            var key = input.label
            while !keys.insert(key).inserted { key += "_value" }
            members.append(.init(key: key, type: input.type, coder: coder, isOptional: isOptional))
        }
        self.init(operation: call.key, type: type, members: members, reason: reason)
    }

    private static func coder(_ body: OpenAPI.Generator.Body, _ type: String) -> Result<String, Reason> {
        switch body {
        case .record(_, let encoding, _): return .success(encoding.isForm ? "Form.JSON(\(type).fields)" : "\(type).coder")
        case .value, .raw(.text): return .success(OpenAPI.Generator.Encoding.json.coder(type))

        case .upload(let shape, let files, _, _):
            let isFree = files.allSatisfy { !shape.required.contains($0.name) }
            return isFree ? .success("HTTP.Body.Multipart.Arguments(\(type).self)") : .failure(.takesFile)

        case .raw, .media: return .failure(.takesBytes)
        case .markup, .query, .none, .other: return .failure(.takesOtherwise)
        }
    }

    func text(unshaped: Set<String>) -> String {
        let types = members.map(\.type)
        let value = { (index: Int) in types.count == 1 ? "values" : "values.\(index)" }
        let nested = types.indices.reduce("()") { "(\($0), \(value($1)))" }
        let read = types.indices.reversed().map { "value.parameters" + String(repeating: ".0", count: $0) + ".1" }
        let lines = members.map { member in
            let isForm = member.coder.hasPrefix("Form.JSON(")
            let coder = isForm && unshaped.contains(member.type) ? "JSON.Unshaped(\(member.coder))" : member.coder
            return "                JSON.Member(\(Name.literal(member.key)), \(coder)\(member.isOptional ? ", absent: .init()" : ""))"
        }
        let given = types.isEmpty ? "(_: Void)" : "values"
        let taken = types.isEmpty ? "_: borrowing Self" : "value: borrowing Self"
        return """
            extension \(type).Input: JSON.Coded {
                public static var coder: some JSON.Coding<Self> {
                    Map.Coder(
                        upstream: JSON.Object(\(lines.isEmpty ? "" : "\n" + lines.joined(separator: ",\n") + "\n            ")),
                        forward: { \(given) throws(JSON.Error) in Self(parameters: \(nested)) },
                        backward: { (\(taken)) throws(JSON.Error) in \(read.count == 1 ? read[0] : "(\(read.joined(separator: ", ")))") }
                    )
                }
            }

            """
    }
}
