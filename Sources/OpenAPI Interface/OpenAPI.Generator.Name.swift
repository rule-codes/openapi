extension OpenAPI.Generator {

    struct Name: Hashable {

        let words: [String]
    }
}

extension OpenAPI.Generator.Name {

    init(_ text: String) {
        var words: [String] = []
        var previous: Character?
        let spelled = text.replacing("+1", with: "plus one").replacing("-1", with: "minus one")
        for character in spelled {
            defer { previous = character }
            guard character.isASCII, character.isLetter || character.isNumber else { continue }
            let continues =
                previous.map { $0.isASCII && ($0.isLetter || $0.isNumber) } == true
                && !character.isUppercase
                && !(character.isLetter && words.last?.allSatisfy(\.isNumber) == true)
            if continues, let last = words.indices.last {
                words[last].append(character)
            } else {
                words.append(character.lowercased())
            }
        }
        self.words = words
    }

    var property: String {
        let words = words.isEmpty ? ["empty"] : words
        let name = words[0] + words.dropFirst().map(Self.capitalized).joined()
        switch name {
        case "self": return "itself"
        case "init": return "initial"
        default: return Self.started(name)
        }
    }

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

    static func literal(_ text: String) -> String {
        "\"" + text.replacing("\\", with: "\\\\").replacing("\"", with: "\\\"") + "\""
    }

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

    static let taken: Set<String> = [
        "Self", "Type", "Protocol", "Coder", "Codec", "String", "Bool", "Double", "Int64", "Fields", "Any", "API", "Path",
        "Interface", "Array", "Optional", "JSON", "XML", "Form", "Never", "Error", "Rest", "Swift", "Body",
    ]

    static let shared: Set<String> = ["Change", "Joined", "Expandable", "Alternatives", "Indirect", "Nested", "Failure"]

    static let reserved: Set<String> = [
        "call", "coproduct", "embed", "embedding", "model", "product", "structure", "cases", "prisms", "folds", "input",
        "output",
    ]
}
