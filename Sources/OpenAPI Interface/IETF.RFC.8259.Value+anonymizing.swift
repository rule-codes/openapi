extension IETF.RFC.`8259`.Value {

    public init(anonymizing described: Self) {
        self = Self.anonymizing(described, holdsNames: false, isProse: false)
    }

    private static func anonymizing(_ value: Self, holdsNames: Bool, isProse: Bool) -> Self {
        switch value {
        case .object(let object):
            var members: [(key: String, value: Self)] = []
            for (key, member) in object {
                if !holdsNames, key == "example" || key == "examples" || key == "x-example" { continue }
                let isProse = !holdsNames && (key == "description" || key == "summary" || key == "title" || key == "default")
                let holds = !holdsNames && JSON_Schema.Location.holdsNames(key)
                members.append((key, anonymizing(member, holdsNames: holds, isProse: isProse)))
            }
            return .object(.init(members))

        case .array(let array):
            return .array(.init(array.map { anonymizing($0, holdsNames: false, isProse: isProse) }))

        case .string(let text):
            return isProse ? .string(String(anonymizing: text)) : value

        case .null, .bool, .number:
            return value
        }
    }
}

extension String {

    fileprivate init(anonymizing text: String) {
        self =
            text
            .replacing(#/[A-Za-z0-9._%+\-]+@(?<domain>[A-Za-z0-9\-]+(?:\.[A-Za-z0-9\-]+)+)/#) { match in
                switch match.output.domain {
                case "example.com", "example.net", "example.org": String(match.output.0)
                default: "user@example.com"
                }
            }
            .replacing(#/\+[1-9](?:[ ().\-]?[0-9]){7,14}/#, with: "+14155550100")
            .replacing(#/\([0-9]{3}\) ?[0-9]{3}[ .\-][0-9]{4}/#, with: "(415) 555-0100")
            .replacing(#/\b[0-9]{3}[.\-][0-9]{3}[.\-][0-9]{4}\b/#, with: "415-555-0100")
            .replacing(#/\b(?<kind>AC|SK)[0-9a-fA-F]{32}\b/#) { match in
                match.output.kind + String(repeating: "a", count: 32)
            }
    }
}
