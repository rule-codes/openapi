extension OpenAPI.Generator {

    struct Name: Hashable {

        let words: [String]
    }
}

extension OpenAPI.Generator.Name {

    init(_ text: String) {
        self.init(text, joiningCapitals: false)
    }

    private init(_ text: String, joiningCapitals: Bool) {
        var words: [String] = []
        var previous: Character?
        let gap = joiningCapitals && text.contains(where: \.isUppercase) ? " " : ""
        let spelled = Array(text.replacing("+1", with: "\(gap)plus one").replacing("-1", with: "\(gap)minus one"))
        let isShouted = joiningCapitals && !text.contains(where: \.isLowercase)
        for (index, character) in spelled.enumerated() {
            defer { previous = character }
            guard character.isASCII, character.isLetter || character.isNumber else { continue }
            let joins =
                joiningCapitals && previous?.isUppercase == true && !spelled[(index + 1)...].prefix(2).allLowercase
                || isShouted && previous?.isNumber == true
            let continues =
                previous.map { $0.isASCII && ($0.isLetter || $0.isNumber) } == true
                && (!character.isUppercase || joins)
                && !(character.isLetter && words.last?.allSatisfy(\.isNumber) == true)
            if continues, let last = words.indices.last {
                words[last] += character.lowercased()
            } else {
                words.append(character.lowercased())
            }
        }
        self.words = words
    }

    var property: String {
        let words = words.isEmpty ? ["empty"] : words
        return Self.started(words[0] + words.dropFirst().map(Self.capitalized).joined())
    }

    static func caseName(_ text: String) -> String { Self(text, joiningCapitals: true).property }

    var type: String {
        Self.started(words.isEmpty ? "Empty" : words.map(Self.capitalized).joined())
    }

    static func isProperty(_ name: String) -> Bool { !name.isEmpty && Self(name).property == name }

    static func isType(_ name: String) -> Bool { !name.isEmpty && Self(name).type == name }

    static func capitalized(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }

    static func escaped(_ name: String) -> String { keywords.contains(name) ? "`\(name)`" : name }

    static func argument(_ label: String) -> String {
        let bare = label.replacing("`", with: "")
        return ["inout", "let", "var"].contains(bare) ? label : bare
    }

    static func parameter(_ label: String) -> String { label == "`self`" ? "self _self" : argument(label) }

    static func local(_ label: String) -> String { label == "`self`" ? "_self" : label }

    static func member(_ label: String) -> String { label == "`self`" ? "self.`self`" : label }

    static func isIdentifier(_ name: String) -> Bool {
        name.first?.isNumber == false && name.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_") }
    }

    static func literal(_ text: String) -> String {
        "\"" + text.replacing("\\", with: "\\\\").replacing("\"", with: "\\\"") + "\""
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
