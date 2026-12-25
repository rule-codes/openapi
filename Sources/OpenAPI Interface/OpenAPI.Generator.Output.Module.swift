extension OpenAPI.Generator.Output {

    public struct Module: Sendable, Hashable {

        public var name: String

        public var files: OpenAPI.Map<String>
    }
}

extension OpenAPI.Generator.Output {

    public func modules() -> [Module] {
        modules(files: 600)
    }

    func modules(files limit: Int) -> [Module] {
        let types = "\(namespace) Types"
        let imported = String(types.map { $0 == " " ? "_" : $0 })
        var shared: OpenAPI.Map<String> = [:]
        if let support = self.types["Support"] { shared["Support"] = support }
        let named = self.types.filter { $0.name != "Support" }.map(\.element)
        for (name, text) in Self.packed(named, into: limit, named: "Types") {
            shared[name] = text
        }
        var own: OpenAPI.Map<String> = ["Exports": "@_exported public import \(imported)\n"]
        for (name, text) in Self.packed(contracts.map(\.element), into: limit, named: "Contracts") {
            own[name] = "public import \(imported)\n" + text
        }
        return [Module(name: types, files: shared), Module(name: namespace, files: own)]
    }

    private struct Declaration {
        let text: String
        let imports: [String: Bool]
    }

    private static let macros = ["Coder_Macros": "@Named(", "Form_Macros": "@Form(", "JSON_Macros": "@Coded("]

    private static func packed(_ texts: [String], into limit: Int, named name: String) -> [(String, String)] {
        let declarations = texts.flatMap(Self.declarations)
        var remaining = declarations.reduce(0) { $0 + $1.text.utf8.count }
        var files: [[Declaration]] = []
        var file: [Declaration] = []
        var size = 0
        for declaration in declarations {
            let left = limit - files.count
            if !file.isEmpty, left > 1, size + declaration.text.utf8.count / 2 > remaining / left {
                remaining -= size
                files.append(file)
                file = []
                size = 0
            }
            file.append(declaration)
            size += declaration.text.utf8.count
        }
        if !file.isEmpty { files.append(file) }
        let width = String(files.count).count
        return files.enumerated().map { index, file in
            let number = String(index + 1)
            return ("\(name).\(String(repeating: "0", count: width - number.count))\(number)", text(file))
        }
    }

    private static func text(_ file: [Declaration]) -> String {
        let imports = file.reduce(into: [String: Bool]()) { imports, declaration in
            imports.merge(declaration.imports) { $0 || $1 }
        }
        let lines = imports.sorted { $0.key < $1.key }
            .map { "\($0.value ? "public " : "")import \($0.key)\n" }
            .joined()
        return (lines.isEmpty ? "" : lines) + "\n" + file.map(\.text).joined(separator: "\n")
    }

    private static func declarations(_ text: String) -> [Declaration] {
        var imports: [String: Bool] = [:]
        var declarations: [Declaration] = []
        var lines: [Substring] = []
        func close() {
            while lines.last?.isEmpty == true { lines.removeLast() }
            if !lines.isEmpty {
                let text = lines.joined(separator: "\n") + "\n"
                let needed = imports.filter { module, _ in macros[module].map { text.contains($0) } ?? true }
                declarations.append(Declaration(text: text, imports: needed))
            }
            lines = []
        }
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            if line.hasPrefix("import ") || line.hasPrefix("public import ") {
                let words = line.split(separator: " ")
                if let module = words.last { imports[String(module)] = words.first == "public" }
                continue
            }
            if line.hasPrefix("extension ") { close() }
            if !lines.isEmpty || !line.isEmpty { lines.append(line) }
        }
        close()
        return declarations
    }
}
