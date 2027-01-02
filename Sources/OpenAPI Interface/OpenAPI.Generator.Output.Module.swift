extension OpenAPI.Generator.Output {

    public struct Module: Sendable, Hashable {

        public var name: String

        public var files: OpenAPI.Map<String>
    }
}

extension OpenAPI.Generator.Output {

    public func modules() -> [Module] {
        modules(files: limit, types: 6_500 * share, contracts: 12_000 * contractsShare, calls: 400_000)
    }

    func modules(files limit: Int, types: Int, contracts size: Int, calls: Int = 400_000) -> [Module] {
        let declarer = namespace.contains(".") ? nil : outer.map(Self.imported)
        let layers = Layers(self.types, of: namespace, declaredBy: declarer, named: typesModule, within: types)
        let scope = scope
        let lower = layers.names.map(Self.imported)
        let contracts = apart(over: size / 2)
        let sizes = Self.sizes(contracts)
        let areas = Set(contracts.filter { $0.element.contains("@Interface(") }.map(\.name))
        let placement = Placement(sizes, of: namespace, within: size)
        let steps = Steps(contracts, of: module, within: calls)
        let root = placement.count
        let names = (0..<root).map { area($0 + 1) } + steps.names
        let exporters = declarer == nil ? (names.prefix(root) + [steps.root]).map(Self.imported) : []
        var placed: [String: [Declaration]] = [:]
        for (name, text) in contracts {
            let number = placement.modules[name] ?? 0
            let place = number == 0 ? steps.step(name) : area(number)
            var declaration = declaration(name, text, sizes.names, areas: areas, placement, layers, root: steps.root, in: place == steps.root)
            for step in steps.above(name) where step != steps.step(name) { declaration.imports[Self.imported(step)] = true }
            declaration.exported = lower.last.map { (module: $0, by: exporters) }
            placed[place, default: []].append(declaration)
        }
        var held: [String: OpenAPI.Map<String>] = [:]
        var shared: OpenAPI.Map<String> = [:]
        let places = names.map { Place(name: $0, text: placed[$0, default: []].map(\.text).joined(separator: "\n")) }
        for (type, text) in apart {
            let use = "\(namespace).\(type)<"
            let users = places.filter { $0.mentions(use) }.map(\.name)
            if users.count == 1, let user = users.first {
                var declaration = Self.declaration(text)
                declaration.space = declarer ?? lower.last
                held[user, default: [:]][type] = Self.text([declaration], scope)
            } else {
                shared[type] = Self.importing(declarer, in: scope.text(text))
            }
        }

        var modules: [Module] = []
        var below: Set<String> = []
        let layered = Dictionary(grouping: self.types.filter { $0.name.hasPrefix("Types.") }) {
            layers.layer(String($0.name.dropFirst("Types.".count)))
        }
        for (number, (name, own)) in zip(layers.names, lower).enumerated() {
            let isTop = number == layers.names.count - 1
            let declarations = layered[number, default: []]
                .map { entry in
                    var declaration = Self.declaration(entry.element)
                    let used = layers.used(in: declaration.text)
                    for (layer, module) in lower.enumerated() where layer != number && used.contains(layer) { declaration.imports[module] = true }
                    if let declarer, layers.isSpace(in: declaration.text) { declaration.imports[declarer] = true }
                    return declaration
                }
            var files: OpenAPI.Map<String> = [:]
            let passed = passed(declarations).subtracting(below).subtracting([own])
            below.formUnion(passed)
            let outside = number == 0 ? passed.union(outer.map { [Self.imported($0)] } ?? []) : passed
            if isTop && number > 0 || !outside.isEmpty { files["Exports"] = Self.exports((isTop ? lower.dropLast() : []) + outside) }
            if number == 0, let support = self.types["Support"], !support.isEmpty { files["Support"] = Self.importing(declarer, in: scope.text(support)) }
            for (name, text) in Self.packed(declarations, into: limit, named: "Types", scope) { files[name] = text }
            if files.isEmpty { files["Support"] = Self.importing(declarer, in: "extension \(namespace) {}\n") }
            if number == 0 { for (type, text) in shared { files[type] = text } }
            modules.append(Module(name: name, files: files))
        }

        for (number, name) in names.enumerated() {
            let isLast = number + 1 == names.count
            let areas = number < root ? [] : (isLast ? names.dropLast() : names.prefix(root)).map(Self.imported)
            let own = placed[name] ?? []
            var files: OpenAPI.Map<String> = [:]
            let passed = passed(own).subtracting(below)
            let needed = Set(own.flatMap { declaration in declaration.imports.filter(\.value).map(\.key) })
            let taken = number < root ? names.prefix(root).map(Self.imported).filter { needed.contains($0) } : []
            let exported = (number <= root || isLast ? lower.suffix(1) + areas : []) + taken
            if !exported.isEmpty || !passed.isEmpty { files["Exports"] = Self.exports(exported + passed) }
            if number <= root, sizes["API"] != nil { files["Contracts"] = holders(number == root ? 0 : number + 1, placement, importing: declarer.map { [$0] } ?? lower.prefix(1)) }
            for (name, text) in Self.packed(own, into: limit, named: "Contracts", scope) { files[name] = text }
            for (name, text) in held[name] ?? [:] { files[name] = text }
            modules.append(Module(name: name, files: files))
        }
        if !arguments.isEmpty { modules.append(argued(limit, scope)) }
        return modules.map(Self.withoutItself)
    }

    private static func withoutItself(_ module: OpenAPI.Generator.Output.Module) -> OpenAPI.Generator.Output.Module {
        let own = imported(module.name)
        var module = module
        for (name, text) in module.files {
            let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
            let kept = lines.filter { $0 != "import \(own)" && $0 != "public import \(own)" }
            guard kept.count != lines.count else { continue }
            module.files[name] = kept.drop(while: \.isEmpty).joined(separator: "\n")
        }
        return module
    }

    private func area(_ number: Int) -> String { "\(module) Contracts \(number)" }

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
        let earlier = imports.prefix { module >= $0.dropFirst($0.hasPrefix("public ") ? "public import ".count : "import ".count) }
        return (earlier + ["public import \(module)"] + lines.dropFirst(earlier.count)).joined(separator: "\n")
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

    private func holders(_ number: Int, _ placement: Placement, importing types: ArraySlice<String>) -> String {
        let holder = placement.holder(number)
        guard number > 0 else {
            return types.map { "public import \($0)\n\n" }.joined() + """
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
            if let parent = Placement.parent(name) {
                text += "\nextension \(placement.type(parent, in: number)) {\n    public enum \(name.dropFirst(parent.count + 1)) {}\n}\n"
            }
        }
    }

    private func declaration(
        _ name: String,
        _ text: String,
        _ contracts: [String],
        areas: Set<String>,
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
        var beneath: Set<Int> = []
        if let number {
            for below in contracts where below.hasPrefix("\(name).") {
                guard let module = placement.modules[below] else { continue }
                if areas.contains(below), Placement.parent(below) == name {
                    beneath.insert(module)
                } else if !areas.contains(below) || placement.isNext(below, beneath: name) {
                    reached.insert(module)
                }
            }
            let parent = Placement.parent(name).map { placement.type($0, in: number) } ?? placement.holder(0)
            let (text, modules) = placement.placed(declaration.text.drop { $0 != "\n" })
            declaration.text = "extension \(parent) {" + text
            stated = modules.union(beneath)
            for child in contracts where Placement.parent(child) == name {
                guard let module = placement.modules[child], module != number else { continue }
                let type = placement.type(child, in: module)
                declaration.text += "\nextension \(placement.type(name, in: number)) {\n    public typealias \(child.dropFirst(name.count + 1)) = \(type)\n}\n"
            }
        } else {
            let lines = declaration.text.split(separator: "\n", omittingEmptySubsequences: false).map { line in
                let parts = line.hasSuffix(" }") ? line.split(separator: " { ", maxSplits: 1, omittingEmptySubsequences: false) : [line]
                let (signature, body) = (parts.prefix(1).joined(), parts.dropFirst().map { " { \($0)" }.joined())
                let (head, tail) = (placement.placed(signature), placement.placed(body))
                reached.formUnion(tail.modules)
                given.formUnion(layers.used(above: body))
                if signature.drop(while: \.isWhitespace).hasPrefix("private ") {
                    reached.formUnion(head.modules)
                    given.formUnion(layers.used(above: signature))
                } else {
                    stated.formUnion(head.modules)
                    named.formUnion(layers.used(above: signature))
                }
                return head.text + tail.text
            }
            declaration.text = lines.joined(separator: "\n")
        }
        for module in stated.union(reached) where module != number && !(module == 0 && isRoot) {
            let name = module == 0 ? root : area(module)
            declaration.imports[Self.imported(name)] = stated.contains(module)
        }
        if number != nil { named = layers.used(above: declaration.text) }
        for (layer, name) in layers.names.enumerated() where named.contains(layer) || given.contains(layer) {
            declaration.imports[Self.imported(name)] = named.contains(layer)
        }
        let top = layers.names.count - 1
        if layers.declarer != nil || !named.contains(top), layers.isSpace(in: declaration.text) {
            declaration.space = layers.declarer ?? layers.names.last.map(Self.imported)
        }
        return declaration
    }

    fileprivate struct Place {
        let name: String
        let text: String
    }

    private struct Declaration {
        var text: String
        var imports: [String: Bool]

        var space: String?

        var exported: (module: String, by: [String])?
    }

    private static func packed(
        _ declarations: [Declaration],
        into limit: Int,
        named name: String,
        _ scope: OpenAPI.Generator.Scope
    ) -> [(String, String)] {
        var remaining = total(declarations.map(\.text.utf8.count))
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
        return zip(1..., files).map { index, file in
            let number = String(index)
            return ("\(name).\(String(repeating: "0", count: max(0, width - number.count)))\(number)", text(file, scope))
        }
    }

    private static func text(_ file: [Declaration], _ scope: OpenAPI.Generator.Scope) -> String {
        var imports = file.reduce(into: [String: Bool]()) { imports, declaration in
            imports.merge(declaration.imports) { $0 || $1 }
        }
        for declaration in file {
            if let space = declaration.space { imports[space] = true }
        }
        for case (let module, let exporters)? in file.map(\.exported) where exporters.contains(where: { imports[$0] == true }) { imports[module] = nil }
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
        while lines.last?.isEmpty == true { _ = lines.popLast() }
        return Declaration(text: lines.joined(separator: "\n") + "\n", imports: imports)
    }
}

extension OpenAPI.Generator.Output.Place {
    fileprivate func mentions(_ use: String) -> Bool { text.contains(use) }
}
