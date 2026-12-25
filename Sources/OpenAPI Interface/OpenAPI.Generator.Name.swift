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
        let name = words[0] + words.dropFirst().map(Self.capitalized).joined()
        switch name {
        case "self": return "itself"
        case "init": return "initial"
        default: return Self.started(name)
        }
    }

    static func caseName(_ text: String) -> String { Self(text, joiningCapitals: true).property }

    static func caseNames(_ values: [String]) -> OpenAPI.Map<String> {
        var taken = Set(values.filter { caseName($0) == $0 })
        var names: OpenAPI.Map<String> = [:]
        for value in values {
            var name = caseName(value)
            if name != value {
                while taken.contains(name) { name += "Value" }
                taken.insert(name)
            }
            names[name] = value
        }
        return names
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

    static let taken: Set<String> = [
        "Self", "Type", "Protocol", "Coder", "Codec", "String", "Bool", "Double", "Int64", "Int32", "UInt", "UInt32", "UInt64", "Fields", "Any", "API", "Path",
        "Interface", "Array", "Optional", "JSON", "XML", "Form", "Never", "Error", "Rest", "Swift", "Body",
    ]

    static let shared: Set<String> = ["Change", "Joined", "Expandable", "Alternatives", "Indirect", "Nested", "Looped", "Failure"]

    static let reserved: Set<String> = [
        "call", "coproduct", "embed", "embedding", "model", "product", "structure", "cases", "prisms", "folds", "input",
        "output",
    ]
}

extension Swift.ArraySlice<Character> {

    fileprivate var allLowercase: Bool { count == 2 && allSatisfy(\.isLowercase) }
}
