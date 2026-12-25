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
        let imported = String(types.map { $0.isLetter || $0.isNumber ? $0 : "_" })
        var shared: OpenAPI.Map<String> = [:]
        if let support = self.types["Support"], !support.isEmpty { shared["Support"] = support }
        let named = self.types.filter { $0.name != "Support" }.map(\.element)
        for (name, text) in Self.packed(named, into: limit, named: "Types") {
            shared[name] = text
        }
        if isOneModule {
            for (name, text) in Self.packed(contracts.map(\.element), into: limit, named: "Contracts") {
                shared[name] = text
            }
            return [Module(name: module, files: shared)]
        }
        if shared.isEmpty { shared["Support"] = "extension \(namespace) {}\n" }
        var own: OpenAPI.Map<String> = ["Exports": "@_exported public import \(imported)\n"]
        for (name, text) in Self.packed(contracts.map(\.element), into: limit, named: "Contracts", importing: imported) {
            own[name] = text
        }
        return [Module(name: types, files: shared), Module(name: module, files: own)]
    }

    private struct Declaration {
        let text: String
        let imports: [String: Bool]
    }

    private static func packed(
        _ texts: [String],
        into limit: Int,
        named name: String,
        importing types: String? = nil
    ) -> [(String, String)] {
        let declarations = texts.map(Self.declaration)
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
            return ("\(name).\(String(repeating: "0", count: width - number.count))\(number)", text(file, importing: types))
        }
    }

    private static func text(_ file: [Declaration], importing types: String?) -> String {
        let imports = file.reduce(into: types.map { [$0: true] } ?? [:]) { imports, declaration in
            imports.merge(declaration.imports) { $0 || $1 }
        }
        let lines = imports.sorted { $0.key < $1.key }
            .map { "\($0.value ? "public " : "")import \($0.key)\n" }
            .joined()
        let text = OpenAPI.Generator.Layout().text(file.map(\.text).joined(separator: "\n"))
        return lines.isEmpty ? text : lines + "\n" + text
    }

    private static func declaration(_ text: String) -> Declaration {
        var imports: [String: Bool] = [:]
        var lines: [Substring] = []
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            if line.hasPrefix("import ") || line.hasPrefix("public import ") {
                let words = line.split(separator: " ")
                if let module = words.last { imports[String(module)] = words.first == "public" }
                continue
            }
            if !lines.isEmpty || !line.isEmpty { lines.append(line) }
        }
        while lines.last?.isEmpty == true { lines.removeLast() }
        return Declaration(text: lines.joined(separator: "\n") + "\n", imports: imports)
    }
}
