extension OpenAPI.Generator.Profile {

    public struct Spelling: Sendable, Hashable {

        public var separator: Character?

        public var ending: String

        public init(separator: Character? = nil, ending: String = "") {
            self.separator = separator
            self.ending = ending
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
            default: throw .unexpected(member, at: place)
            }
        }
    }

    func words(_ segments: ArraySlice<OpenAPI.Path.Segment>) -> [OpenAPI.Generator.Route.Word]? {
        var words: [OpenAPI.Generator.Route.Word] = []
        for (index, segment) in zip(segments.indices, segments) {
            let parts = index == segments.indices.last ? trimmed(segment.parts) : segment.parts
            guard parts.count == 1 else { return nil }
            switch parts[0] {
            case .parameter(let name): words.append(.parameter(name))
            case .literal(let text): words += split(text).map { .literal($0) }
            }
        }
        return words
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
