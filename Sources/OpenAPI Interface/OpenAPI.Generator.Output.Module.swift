extension OpenAPI.Generator.Output {

    public struct Module: Sendable, Hashable {

        public var name: String

        public var files: OpenAPI.Map<String>
    }
}

extension OpenAPI.Generator.Output {

    public func modules() -> [Module] {
        modules(files: 600, types: 650_000, contracts: 1_200_000, calls: 400_000)
    }

    func modules(files limit: Int, types: Int, contracts size: Int, calls: Int = 400_000) -> [Module] {
        let declarer = namespace.contains(".") ? nil : outer.map(Self.imported)
        let layers = Layers(self.types, of: namespace, declaredBy: declarer, within: types)
        let scope = scope
        let lower = layers.names.map(Self.imported)
        var modules: [Module] = []
        var below: Set<String> = []
        for (number, name) in layers.names.enumerated() {
            let isTop = number == layers.names.count - 1
            let declarations = self.types.filter { $0.name.hasPrefix("Types.") && layers.layer(String($0.name.dropFirst("Types.".count))) == number }
                .map { entry in
                    var declaration = Self.declaration(entry.element)
                    for layer in layers.used(in: declaration.text) where layer != number { declaration.imports[lower[layer]] = true }
                    if let declarer, layers.isSpace(in: declaration.text) { declaration.imports[declarer] = true }
                    return declaration
                }
            var files: OpenAPI.Map<String> = [:]
            let passed = passed(declarations).subtracting(below).subtracting([lower[number]])
            below.formUnion(passed)
            let outside = number == 0 ? passed.union(outer.map { [Self.imported($0)] } ?? []) : passed
            if isTop && number > 0 || !outside.isEmpty { files["Exports"] = Self.exports((isTop ? lower.dropLast() : []) + outside) }
            if number == 0, let support = self.types["Support"], !support.isEmpty { files["Support"] = Self.importing(declarer, in: scope.text(support)) }
            for (name, text) in Self.packed(declarations, into: limit, named: "Types", scope) { files[name] = text }
            if files.isEmpty { files["Support"] = Self.importing(declarer, in: "extension \(namespace) {}\n") }
            modules.append(Module(name: name, files: files))
        }

        let contracts = apart(over: size / 2)
        let sizes = Self.sizes(contracts)
        let placement = Placement(sizes, of: namespace, within: size)
        let steps = Steps(contracts, of: module, within: calls)
        var placed: [[Declaration]] = Array(repeating: [], count: placement.count + steps.names.count)
        let names = (0..<placement.count).map { "\(module) Contracts \($0 + 1)" } + steps.names
        let root = placement.count
        for (name, text) in contracts {
            let number = placement.modules[name].map { $0 == 0 ? root : $0 - 1 } ?? root + steps.step(name)
            var declaration = declaration(name, text, sizes.names, placement, layers, root: names[root], in: number == root)
            for step in steps.above(name) where step != steps.step(name) { declaration.imports[Self.imported(names[root + step])] = true }
            declaration.exporter = declarer == nil ? Self.imported(names[root]) : nil
            placed[number].append(declaration)
        }
        var held: [Int: OpenAPI.Map<String>] = [:]
        for (type, text) in apart {
            let users = placed.indices.filter { number in placed[number].contains { $0.text.contains("\(namespace).\(type)<") } }
            if users.count == 1, let number = users.first {
                var declaration = Self.declaration(text)
                declaration.space = declarer ?? lower.last
                held[number, default: [:]][type] = Self.text([declaration], scope)
            } else {
                modules[0].files[type] = Self.importing(declarer, in: scope.text(text))
            }
        }
        for (number, name) in names.enumerated() {
            let isLast = number + 1 == names.count
            let areas = number < root ? [] : names[..<(isLast ? number : root)].map(Self.imported)
            var files: OpenAPI.Map<String> = [:]
            let passed = passed(placed[number]).subtracting(below)
            let own = number <= root || isLast ? lower.suffix(1) + areas : []
            if !own.isEmpty || !passed.isEmpty { files["Exports"] = Self.exports(own + passed) }
            if number <= root { files["Contracts"] = holders(number == root ? 0 : number + 1, placement, importing: declarer ?? lower[0]) }
            for (name, text) in Self.packed(placed[number], into: limit, named: "Contracts", scope) { files[name] = text }
            for (name, text) in held[number] ?? [:] { files[name] = text }
            modules.append(Module(name: name, files: files))
        }
        if !arguments.isEmpty { modules.append(argued(limit, scope)) }
        return modules
    }

    private func passed(_ declarations: [Declaration]) -> Set<String> {
        let imported = declarations.reduce(into: Set<String>()) { $0.formUnion($1.imports.keys) }
        return Surface(declarations.map(\.text)).modules(importing: imported, formats: formats)
    }

    private func argued(_ limit: Int, _ scope: OpenAPI.Generator.Scope) -> Module {
        let contracts = Self.imported(module)
        let declarations = arguments.map { _, text in
            var imports = OpenAPI.Generator.Offers.imports(for: text, formats: formats)
            imports[contracts] = true
            return Declaration(text: text, imports: imports)
        }
        var files: OpenAPI.Map<String> = ["Exports": Self.exports([contracts, "HTTP_Router_Arguments"])]
        for (name, text) in Self.packed(declarations, into: limit, named: "Arguments", scope) { files[name] = text }
        return Module(name: "\(module) Arguments", files: files)
    }

    private static func importing(_ module: String?, in text: String) -> String {
        guard let module else { return text }
        let line = "public import \(module)\n"
        guard !text.hasPrefix(line), !text.contains("\n\(line)") else { return text }
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
        let imports = lines.prefix { $0.hasPrefix("import ") || $0.hasPrefix("public import ") }
        guard !imports.isEmpty else { return line + "\n" + text }
        let place = imports.firstIndex { $0.split(separator: " ").last.map { module < $0 } ?? false } ?? imports.endIndex
        return (lines[..<place] + ["public import \(module)"] + lines[place...]).joined(separator: "\n")
    }

    private static func exports(_ modules: some Swift::Sequence<String>) -> String {
        Set(modules).sorted().map { "@_exported public import \($0)\n" }.joined()
    }

    private static func sizes(_ contracts: OpenAPI.Map<String>) -> OpenAPI.Map<Int> {
        var sizes: OpenAPI.Map<Int> = [:]
        for (name, text) in contracts where name == "API" || name.hasPrefix("API.") {
            sizes[name] = text.utf8.count + text.ranges(of: "@HTTP.Route<").count * Placement.call
        }
        return sizes
    }

    private func apart(over limit: Int) -> OpenAPI.Map<String> {
        let sizes = Self.sizes(contracts)
        var parted: OpenAPI.Map<String> = [:]
        for (name, text) in contracts {
            guard let request = requests[name], let size = sizes[name], size > limit else {
                parted[name] = text
                continue
            }
            let whole = "extension \(namespace).\(name)"
            var kept: [Substring] = []
            var moved: [Substring] = []
            for block in Self.declaration(text).text.split(separator: "\n\nextension ") {
                let holder = "extension " + (kept.isEmpty ? block.dropFirst("extension ".count) : block)
                let isMoved = holder.hasPrefix("\(whole).\(request).") || holder.hasPrefix("\(whole).\(request) {")
                if isMoved || holder.hasPrefix("\(whole) {\n    public enum \(request) {}") {
                    moved.append(block)
                } else {
                    kept.append(block)
                }
            }
            parted[name] = OpenAPI.Generator.Support.file(kept.joined(separator: "\n\nextension ") + "\n", codes: coding.contains(name), formats: formats)
            parted["\(name).\(request)"] = OpenAPI.Generator.Support.file("extension " + moved.joined(separator: "\n\nextension ") + "\n", formats: formats)
        }
        return parted
    }

    private func holders(_ number: Int, _ placement: Placement, importing types: String) -> String {
        let holder = placement.holder(number)
        guard number > 0 else {
            return """
                public import \(types)

                public enum \(holder) {}

                extension \(namespace) {
                    public typealias API = \(holder).API
                }

                """
        }
        var above: Set<String> = []
        for (name, module) in placement.modules where module == number {
            var name = name
            while let parent = Placement.parent(name), parent != "API", placement.modules[parent] != number {
                above.insert(parent)
                name = parent
            }
        }
        return above.sorted().reduce(into: "public enum \(holder) {}\n") { text, name in
            guard let parent = Placement.parent(name) else { return }
            text += "\nextension \(placement.type(parent, in: number)) {\n    public enum \(name.dropFirst(parent.count + 1)) {}\n}\n"
        }
    }

    private func declaration(
        _ name: String,
        _ text: String,
        _ contracts: [String],
        _ placement: Placement,
        _ layers: Layers,
        root: String,
        in isRoot: Bool
    ) -> Declaration {
        var declaration = Self.declaration(text)
        let number = placement.modules[name]
        var stated: Set<Int> = []
        var named: Set<Int> = []
        var given: Set<Int> = []
        var reached = Set((self.reached[name] ?? []).compactMap { placement.modules[$0] })
        if let number {
            let parent = Placement.parent(name).map { placement.type($0, in: number) } ?? placement.root
            let (text, modules) = placement.placed(declaration.text.drop { $0 != "\n" })
            declaration.text = "extension \(parent) {" + text
            stated = modules
            for child in contracts where Placement.parent(child) == name && placement.modules[child] != number {
                let type = placement.type(child, in: placement.modules[child] ?? 0)
                declaration.text += "\nextension \(placement.type(name, in: number)) {\n    public typealias \(child.dropFirst(name.count + 1)) = \(type)\n}\n"
            }
        } else {
            let lines = declaration.text.split(separator: "\n", omittingEmptySubsequences: false).map { line in
                let body = line.hasSuffix(" }") ? line.firstRange(of: " { ")?.lowerBound ?? line.endIndex : line.endIndex
                let (head, tail) = (placement.placed(line[..<body]), placement.placed(line[body...]))
                stated.formUnion(head.modules)
                reached.formUnion(tail.modules)
                named.formUnion(layers.used(above: line[..<body]))
                given.formUnion(layers.used(above: line[body...]))
                return head.text + tail.text
            }
            declaration.text = lines.joined(separator: "\n")
        }
        for module in stated.union(reached) where module != number && !(module == 0 && isRoot) {
            let name = module == 0 ? root : "\(self.module) Contracts \(module)"
            declaration.imports[Self.imported(name)] = stated.contains(module)
        }
        if number != nil { named = layers.used(above: declaration.text) }
        for layer in named.union(given) { declaration.imports[Self.imported(layers.names[layer])] = named.contains(layer) }
        let top = layers.names.count - 1
        if layers.declarer != nil || !named.contains(top), layers.isSpace(in: declaration.text) {
            declaration.space = layers.declarer ?? Self.imported(layers.names[top])
        }
        return declaration
    }

    private struct Declaration {
        var text: String
        var imports: [String: Bool]

        var space: String?

        var exporter: String?
    }

    private static func packed(
        _ declarations: [Declaration],
        into limit: Int,
        named name: String,
        _ scope: OpenAPI.Generator.Scope
    ) -> [(String, String)] {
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
            return ("\(name).\(String(repeating: "0", count: width - number.count))\(number)", text(file, scope))
        }
    }

    private static func text(_ file: [Declaration], _ scope: OpenAPI.Generator.Scope) -> String {
        var imports = file.reduce(into: [String: Bool]()) { imports, declaration in
            imports.merge(declaration.imports) { $0 || $1 }
        }
        for declaration in file {
            guard let space = declaration.space, declaration.exporter.map({ imports[$0] != true }) ?? true else { continue }
            imports[space] = true
        }
        let lines = imports.sorted { $0.key < $1.key }
            .map { "\($0.value ? "public " : "")import \($0.key)\n" }
            .joined()
        let text = OpenAPI.Generator.Layout().text(scope.text(file.map(\.text).joined(separator: "\n")))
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
