extension IETF.RFC.`8259`.Value {

    public init(anonymizing described: Self) {
        var listed: Set<String> = []
        described.listed(into: &listed)
        self = described.anonymized(holdsNames: false, as: .structure, listed: listed)
    }

    private enum Reading {

        case structure

        case prose

        case example
    }

    private func listed(into listed: inout Set<String>) {
        switch self {
        case .object(let object):
            for (key, member) in object {
                if key == "enum", let values = member.array { listed.formUnion(values.compactMap(\.string)) }
                member.listed(into: &listed)
            }

        case .array(let array):
            for element in array { element.listed(into: &listed) }

        case .null, .bool, .number, .string:
            break
        }
    }

    private func anonymized(holdsNames: Bool, as reading: Reading, listed: Set<String>) -> Self {
        switch self {
        case .object(let object):
            return .object(
                .init(
                    object.map { key, member in
                        let isExample = !holdsNames && (key == "example" || key == "examples" || key == "x-example")
                        let isProse = !holdsNames && (key == "description" || key == "summary" || key == "title" || key == "default")
                        let read: Reading = reading == .example || isExample ? .example : isProse ? .prose : .structure
                        let holds = !holdsNames && JSON_Schema.Location.holdsNames(key)
                        return (key, member.anonymized(holdsNames: holds, as: read, listed: listed))
                    }
                )
            )

        case .array(let array):
            return .array(.init(array.map { $0.anonymized(holdsNames: false, as: reading, listed: listed) }))

        case .string(let text):
            switch reading {
            case .structure: return self
            case .prose: return .string(String(anonymizingProse: text))
            case .example: return listed.contains(text) ? self : .string(String(anonymizingExample: text))
            }

        case .null, .bool, .number:
            return self
        }
    }
}

extension String {

    fileprivate init(anonymizingProse text: String) {
        self =
            text
            .replacing(#/[A-Za-z0-9._%+\-]+@(?<domain>[A-Za-z0-9\-]+(?:\.[A-Za-z0-9\-]+)+)/#) { match in
                switch match.output.domain {
                case "example.com", "example.net", "example.org": String(match.output.0)
                default: "user@example.com"
                }
            }
            .replacing(#/\+[1-9](?:[ ().\-]{0,2}[0-9]){7,14}/#, with: "+14155550100")
            .replacing(#/\([0-9]{3}\) ?[0-9]{3}[ .\-][0-9]{4}/#, with: "(415) 555-0100")
            .replacing(#/\b[0-9]{3}[.\-][0-9]{3}[.\-][0-9]{4}\b/#, with: "415-555-0100")
            .replacing(#/\b(?<kind>AC|SK)[0-9a-fA-F]{32}\b/#) { match in
                match.output.kind + String(repeating: "a", count: 32)
            }
    }

    fileprivate init(anonymizingExample text: String) {
        if text.isEmpty
            || text.wholeMatch(of: #/[0-9]{4}-[0-9]{2}-[0-9]{2}(?:[T ][0-9:.]+(?:Z|[+\-][0-9]{2}:?[0-9]{2})?)?/#) != nil
            || text.wholeMatch(of: #/[A-Z][a-z]{2}, [0-9]{1,2} [A-Z][a-z]{2} [0-9]{4} [0-9:]{8} [+\-][0-9]{4}/#) != nil
            || text.wholeMatch(of: #/-?[0-9]{1,6}(?:\.[0-9]+)?|true|false|[A-Z]{2,3}|[a-z]{2}-[A-Z]{2}/#) != nil
        {
            self = text
        } else if let identifier = text.wholeMatch(of: #/(?<kind>[A-Z]{2})[0-9a-fA-F]{32}/#) {
            self = identifier.output.kind + String(repeating: "a", count: 32)
        } else if text.wholeMatch(of: #/\+[0-9() .\-]{7,}/#) != nil {
            self = "+14155550100"
        } else if text.wholeMatch(of: #/[0-9() .\-]{7,}/#) != nil {
            self = "(415) 555-0100"
        } else if text.wholeMatch(of: #/[^@ :\/]+@[^@ ]+/#) != nil {
            self = "user@example.com"
        } else if text.wholeMatch(of: #/(?:sips?|client):.+/#) != nil {
            self = "sip:user@example.com"
        } else if text.wholeMatch(of: #/[a-z]+:\/\/.*/#) != nil {
            self = "https://example.com"
        } else {
            self = "example"
        }
    }
}
