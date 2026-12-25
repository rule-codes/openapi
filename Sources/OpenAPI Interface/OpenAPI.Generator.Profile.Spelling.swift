extension OpenAPI.Generator.Profile {

    public struct Spelling: Sendable, Hashable {

        public var separator: Character?

        public var ending: String

        public var verb: Character?

        public init(separator: Character? = nil, ending: String = "", verb: Character? = nil) {
            self.separator = separator
            self.ending = ending
            self.verb = verb
        }
    }
}

extension OpenAPI.Generator.Profile.Spelling {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        self.init()
        for (name, member) in try OpenAPI.Map(members: value, at: location) {
            let place = location.appending(name)
            let text = try member.text(at: place)
            switch name {
            case "separator" where text.count == 1: separator = text.first
            case "ending": ending = text
            case "verb" where text.count == 1: verb = text.first
            default: throw .unexpected(member, at: place)
            }
        }
    }

    func words(_ segments: ArraySlice<OpenAPI.Path.Segment>) -> [OpenAPI.Generator.Route.Word]? {
        let segments = segments.last?.parts.isEmpty == true ? segments.dropLast() : segments
        var words: [OpenAPI.Generator.Route.Word] = []
        for (index, segment) in zip(segments.indices, segments) {
            let isLast = index == segments.indices.last
            var parts = isLast ? trimmed(segment.parts) : segment.parts
            var action: String?
            if isLast, let (rest, name) = acted(parts) { (parts, action) = (rest, name) }
            guard parts.count == 1 else { return nil }
            switch parts[0] {
            case .parameter(let name): words.append(.parameter(name))
            case .literal(let text): words += split(text).map { .literal($0) }
            }
            if let action { words.append(.literal(action)) }
        }
        return words
    }

    func acts(_ segment: OpenAPI.Path.Segment?) -> Bool {
        acted(trimmed(segment?.parts ?? [])) != nil
    }

    private func acted(_ parts: [OpenAPI.Path.Part]) -> (rest: [OpenAPI.Path.Part], name: String)? {
        guard let verb, case .literal(let text)? = parts.last, let mark = text.lastIndex(of: verb) else { return nil }
        let name = String(text[text.index(after: mark)...])
        let before = String(text[..<mark])
        guard !name.isEmpty else { return nil }
        return (parts.dropLast() + (before.isEmpty ? [] : [.literal(before)]), name)
    }

    func splits(_ segment: OpenAPI.Path.Segment?) -> Bool {
        guard case .literal(let text)? = trimmed(segment?.parts ?? []).first else { return false }
        return split(text).count > 1
    }

    private func trimmed(_ parts: [OpenAPI.Path.Part]) -> [OpenAPI.Path.Part] {
        guard !ending.isEmpty, case .literal(let text)? = parts.last, text.hasSuffix(ending) else { return parts }
        let rest = String(text.dropLast(ending.count))
        return parts.dropLast() + (rest.isEmpty ? [] : [.literal(rest)])
    }

    private func split(_ text: String) -> [String] {
        guard let separator else { return [text] }
        return text.split(separator: separator).map(String.init)
    }
}
