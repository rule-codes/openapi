extension OpenAPI.Generator {

    struct Name: Hashable {

        let property: String

        let type: String
    }
}

extension OpenAPI.Generator.Name {

    init(_ text: String) {
        let joined = Self.words(of: text, joiningCapitals: true)
        let split = Self.words(of: text, joiningCapitals: false)
        property = Self.lowered(joined.isEmpty ? ["empty"] : joined)
        type = Self.started((split.isEmpty ? ["empty"] : split).map(Self.capitalized).joined())
    }

    private static func words(of text: String, joiningCapitals: Bool) -> [String] {
        var words: [String] = []
        var previous: Character?
        let gap = joiningCapitals && text.contains(where: \.isUppercase) ? " " : ""
        let spelled = Array(signed(text.substituting("+1", with: "\(gap)plus one"), gap: gap))
        let isShouted = joiningCapitals && !text.contains(where: \.isLowercase)
        for (index, character) in spelled.enumerated() {
            defer { previous = character }
            guard character.isASCII, character.isLetter || character.isNumber else { continue }
            let joins =
                joiningCapitals && previous?.isUppercase == true && !spelled.dropFirst(index).dropFirst().prefix(2).allLowercase
                || isShouted && previous?.isNumber == true
            let continues =
                previous.map { $0.isASCII && ($0.isLetter || $0.isNumber) } == true
                && (!character.isUppercase || joins)
                && !(character.isLetter && words.last?.allSatisfy(\.isNumber) == true)
            if continues, let last = words.popLast() {
                words.append(last + character.lowercased())
            } else {
                words.append(character.lowercased())
            }
        }
        return words
    }

    private static func signed(_ text: String, gap: String) -> String {
        let parts = text.split(separator: "-1", omittingEmptySubsequences: false)
        var signed = ""
        for (index, part) in parts.enumerated() {
            let isJoined = signed.last.map { $0.isLetter || $0.isNumber } == true
            if index > 0 { signed += isJoined ? "-1" : "\(gap)minus one" }
            signed += part
        }
        return signed
    }

    private static func lowered(_ words: [String]) -> String {
        started(words.prefix(1).joined() + words.dropFirst().map(capitalized).joined())
    }

    static func isEmpty(_ text: String) -> Bool { words(of: text, joiningCapitals: true).isEmpty }

    static func isProperty(_ name: String) -> Bool {
        !name.isEmpty && lowered(words(of: name, joiningCapitals: false)) == name
    }

    static func isType(_ name: String) -> Bool { !name.isEmpty && Self(name).type == name }

    static func capitalized(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }

    static func escaped(_ name: String) -> String { keywords.contains(name) ? "`\(name)`" : name }

    static func argument(_ label: String) -> String {
        let bare = label.substituting("`", with: "")
        return ["inout", "let", "var"].contains(bare) ? label : bare
    }

    static func parameter(_ label: String) -> String { label == "`self`" ? "self _self" : argument(label) }

    static func local(_ label: String) -> String { label == "`self`" ? "_self" : label }

    static func member(_ label: String) -> String { label == "`self`" ? "self.`self`" : label }

    static func isIdentifier(_ name: String) -> Bool {
        name.first?.isNumber == false && name.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_") }
    }

    static func bare(_ name: String) -> String { name.filter { $0 != "`" } }

    static func quoted(_ name: String) -> String { name.first?.isNumber == true ? "`\(name)`" : name }

    static func literal(_ text: String) -> String {
        "\"" + text.substituting("\\", with: "\\\\").substituting("\"", with: "\\\"") + "\""
    }

    static func constant(_ value: IETF.RFC.`8259`.Value) -> String { value.string.map { literal($0) } ?? "\(value.bool == true)" }

    static func snake(_ name: String) -> String {
        name.reduce(into: "") { text, character in
            text += character.isUppercase ? "_" + character.lowercased() : String(character)
        }
    }

    private static func started(_ name: String) -> String { name.first?.isNumber == true ? "_" + name : name }

    private static let keywords: Set<String> = [
        "associatedtype", "class", "deinit", "enum", "extension", "fileprivate", "func", "import", "init", "inout",
        "internal", "let", "operator", "private", "precedencegroup", "protocol", "public", "rethrows", "static",
        "struct", "subscript", "typealias", "var", "break", "case", "catch", "continue", "default", "defer", "do", "else",
        "fallthrough", "for", "guard", "if", "in", "repeat", "return", "throw", "switch", "where", "while", "as", "false",
        "is", "nil", "self", "Self", "super", "throws", "true", "try", "Any", "Type", "Protocol",
    ]
}

extension Swift.ArraySlice<Character> {

    fileprivate var allLowercase: Bool { count == 2 && allSatisfy(\.isLowercase) }
}
