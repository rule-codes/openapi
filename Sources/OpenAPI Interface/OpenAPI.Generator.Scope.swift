extension OpenAPI.Generator {

    struct Scope {

        private let names: [String: String]
    }
}

extension OpenAPI.Generator.Scope {

    private static let library: Set<String> = [
        "Bool", "CustomStringConvertible", "Double", "Error", "ExpressibleByArrayLiteral", "Hashable", "Int32", "Int64", "Never",
        "RawRepresentable", "Sendable", "Set", "String", "UInt", "UInt32", "UInt64", "UInt8",
    ]

    private static let modules: Set<String> = ["Byte", "Form", "HTTP", "IETF", "ISO", "JSON", "XML"]

    private static let macros = [
        "Absent": "Coder_Macros", "Coded": "JSON_Macros", "Form": "Form_Macros", "Named": "Coder_Macros", "Prefixed": "Form_Macros", "Remaining": "Form_Macros", "Rest": "JSON_Macros",
    ]

    init(_ declared: Set<String>) {
        var names: [String: String] = [:]
        for name in declared {
            if name == "Any" {
                names[name] = "`Any`"
            } else if Self.library.contains(name) {
                names[name] = "Swift.\(name)"
            } else if Self.modules.contains(name) {
                names[name] = "\(name)::\(name)"
            } else if Self.macros[name] != nil {
                names[name] = name
            }
        }
        self.names = names
    }

    static func qualifies(_ name: String) -> Bool { library.contains(name) || modules.contains(name) }

    static func declared(in text: String) -> Set<String> {
        var declared: Set<String> = []
        for line in text.split(separator: "\n") {
            let words = line.split(separator: " ")
            guard let index = words.firstIndex(where: { ["struct", "enum", "protocol", "typealias", "extension"].contains($0) }), index + 1 < words.count else { continue }
            let name = words[index + 1].prefix { isWord($0) || $0 == "." }.split(separator: ".").last ?? ""
            declared.insert(String(name))
        }
        return declared
    }

    func text(_ text: String) -> String {
        guard !names.isEmpty else { return text }
        var written = ""
        var word = ""
        var last = ""
        var isText = false
        var isEscaped = false
        func end(before next: Character?) {
            defer {
                if !word.isEmpty { last = word }
                word = ""
            }
            let previous = written.last
            let isDeclared = ["struct", "enum", "protocol", "typealias", "import"].contains(last) && previous == " "
            let isMember = previous == "." || previous == ":" || isDeclared
            let macro = previous == "@" && next == "(" || word == "Rest" ? Self.macros[word] : nil
            guard previous != "`", word == "Any" && last != "as" || word != "Any" && !isMember, let name = names[word], previous != "@" || word == "HTTP" || macro != nil else {
                written += word
                return
            }
            written += previous == "@" ? (macro.map { "\($0)::\(word)" } ?? name) : name
        }
        for character in text {
            if !isText, Self.isWord(character) {
                word.append(character)
                continue
            }
            if !isText { end(before: character) }
            written.append(character)
            if isEscaped {
                isEscaped = false
            } else if isText, character == "\\" {
                isEscaped = true
            } else if character == "\"" {
                isText.toggle()
            }
        }
        end(before: nil)
        return written
    }

    private static func isWord(_ character: Character) -> Bool { character.isLetter || character.isNumber || character == "_" }
}
