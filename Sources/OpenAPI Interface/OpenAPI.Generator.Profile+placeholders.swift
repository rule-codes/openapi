extension OpenAPI.Generator.Profile {

    public static let placeholder = "placeholder"

    public func placeholding(
        _ text: String,
        with others: [IETF.RFC.`8259`.Value] = [],
        read: (String) -> IETF.RFC.`8259`.Value?
    ) throws(OpenAPI.Generator.Error) -> String {
        guard !placeholders.isEmpty else { return text }
        guard let original = read(text) else { throw refused(placeholders, .unwritten) }
        var refusals: [OpenAPI.Generator.Refusal] = []
        var held: [(tokens: ArraySlice<String>, place: String, text: String)] = []
        for place in placeholders {
            guard let location = JSON_Schema.Location(pointer: place), location.isExample else {
                refusals.append(.init(kind: .placeholder, entry: place, reason: .unexampled))
                continue
            }
            let tokens = location.tokens[...]
            guard let value = original.value(at: tokens)?.string, !value.isEmpty else {
                refusals.append(.init(kind: .placeholder, entry: place, reason: .missing))
                continue
            }
            if value != Self.placeholder { held.append((tokens, place, value)) }
        }
        guard refusals.isEmpty else { throw .profile(refusals) }
        guard !held.isEmpty else { return text }

        var replaced = text
        let forms = Set(held.flatMap { Self.forms(of: $0.text) })
        for form in forms.sorted(by: { ($0.utf8.count, $0) > ($1.utf8.count, $1) }) {
            replaced = replaced.replacing(form, with: Self.placeholder)
        }
        var expected = original
        for entry in held { expected = expected.setting(.string(Self.placeholder), at: entry.tokens) }
        guard let after = read(replaced) else { throw refused(held.map(\.place), .unwritten) }
        let differences = after.differences(from: expected, at: JSON_Schema.Location()).map(\.description)
        guard differences.isEmpty else {
            throw .profile(
                differences.map { place in
                    .init(kind: .placeholder, entry: place, reason: placeholders.contains(place) ? .unwritten : .shared)
                }
            )
        }

        let before = try output(original, with: others)
        guard !gives(before, from: after, with: others) else { return replaced }
        let depended = held.filter { entry in
            !gives(before, from: original.setting(.string(Self.placeholder), at: entry.tokens), with: others)
        }
        throw refused((depended.isEmpty ? held : depended).map(\.place), .depended)
    }

    private func refused(_ places: [String], _ reason: OpenAPI.Generator.Refusal.Reason) -> OpenAPI.Generator.Error {
        .profile(places.map { .init(kind: .placeholder, entry: $0, reason: reason) })
    }

    private func gives(
        _ expected: OpenAPI.Generator.Output,
        from described: IETF.RFC.`8259`.Value,
        with others: [IETF.RFC.`8259`.Value]
    ) -> Bool {
        do throws(OpenAPI.Generator.Error) {
            return try output(described, with: others) == expected
        } catch {
            return false
        }
    }

    private func output(
        _ described: IETF.RFC.`8259`.Value,
        with others: [IETF.RFC.`8259`.Value]
    ) throws(OpenAPI.Generator.Error) -> OpenAPI.Generator.Output {
        let document: OpenAPI.Document
        do throws(OpenAPI.Error) {
            document = try OpenAPI.Document(try description(described, with: others))
        } catch {
            throw .description(error)
        }
        return try OpenAPI.Generator(document, profile: self).output()
    }

    private static func forms(of text: String) -> [String] {
        let encoded = IETF.RFC.`8259`.Encode.encode(.string(text), options: .init())
        let escaped = String(String(decoding: encoded, as: UTF8.self).dropFirst().dropLast())
        return [text, escaped, escaped.replacing("/", with: "\\/"), text.replacing("'", with: "''")]
    }
}
