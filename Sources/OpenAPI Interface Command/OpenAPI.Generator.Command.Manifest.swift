#if Command
    import OpenAPI_Interface

    extension OpenAPI.Generator.Command {

        struct Manifest {

            private var tokens: [Token] = []
        }
    }

    extension OpenAPI.Generator.Command.Manifest {

        private enum Token: Equatable {
            case word(Substring)
            case text(String)
            case mark(Character)
        }

        init(_ source: String) {
            var rest = source[...]
            while let character = rest.first {
                if rest.hasPrefix("//") {
                    rest = rest.drop { $0 != "\n" }
                } else if rest.hasPrefix("/*") {
                    rest = rest.dropFirst(2)
                    while !rest.isEmpty, !rest.hasPrefix("*/") { rest = rest.dropFirst() }
                    rest = rest.dropFirst(2)
                } else if character == "\"" {
                    var text = ""
                    rest = rest.dropFirst()
                    while let next = rest.popFirst(), next != "\"" {
                        if next == "\\", let escaped = rest.popFirst() { text.append(escaped) } else { text.append(next) }
                    }
                    tokens.append(.text(text))
                } else if character.isLetter || character == "_" {
                    let word = rest.prefix { $0.isLetter || $0.isNumber || $0 == "_" }
                    tokens.append(.word(word))
                    rest = rest[word.endIndex...]
                } else {
                    if !character.isWhitespace { tokens.append(.mark(character)) }
                    rest = rest.dropFirst()
                }
            }
        }

        func changes(for modules: [OpenAPI.Generator.Output.Module], contracts: String) -> [String] {
            let targets = targets
            let products = products
            let current = Set(modules.map(\.name))
            let written = Dictionary(current.map { (Self.imported($0), $0) }) { first, _ in first }
            let isDropped = Self.dropped(beside: current, contracts: contracts)
            var changes = Set(tokens.compactMap { if case .text(let name) = $0, isDropped(name) { name } else { nil } })
                .sorted()
                .map { "take out the target \"\($0)\": remove its declaration and every dependency on it" }
            for module in modules {
                let declared = targets[module.name]
                let missing = Self.imports(of: module).subtracting([Self.imported(module.name)]).subtracting(declared ?? [])
                if declared != nil, missing.isEmpty { continue }
                let entries = missing.sorted().map { name in
                    if let own = written[name] { return ".target(name: \"\(own)\")" }
                    if let product = products[name] { return ".product(name: \"\(product.name)\", package: \"\(product.package)\")" }
                    return "the product of the module \(name), with its package and, where it has one, its trait"
                }
                changes.append(
                    declared == nil
                        ? "add the target \"\(module.name)\", with the dependencies \(entries.joined(separator: ", "))"
                        : "add to the dependencies of the target \"\(module.name)\": \(entries.joined(separator: ", "))"
                )
            }
            return changes
        }

        static func dropped(beside current: Set<String>, contracts: String) -> (String) -> Bool {
            var families = Set(current.map { String(Self.family($0) ?? $0[...]) })
            families.remove(contracts)
            families.formUnion(["\(contracts) Contracts", "\(contracts) Calls"])
            return { name in
                guard !current.contains(name), let family = Self.family(name) else { return false }
                return families.contains(String(family))
            }
        }

        private static func family(_ name: String) -> Substring? {
            guard let space = name.lastIndex(of: " ") else { return nil }
            let number = name[name.index(after: space)...]
            return !number.isEmpty && number.allSatisfy(\.isNumber) ? name[..<space] : nil
        }

        private static func imported(_ name: String) -> String {
            String(name.map { $0 == " " || $0 == "-" ? "_" : $0 })
        }

        private static func imports(of module: OpenAPI.Generator.Output.Module) -> Set<String> {
            var imports: Set<String> = []
            for (_, text) in module.files {
                for line in text.split(separator: "\n") where !line.hasPrefix(" ") {
                    let words = line.split(separator: " ")
                    if words.dropLast().last == "import", let name = words.last { imports.insert(String(name)) }
                }
            }
            return imports
        }

        private var products: [String: (name: String, package: String)] {
            var products: [String: (name: String, package: String)] = [:]
            for index in tokens.indices where tokens[index...].starts(with: [.mark("."), .word("product"), .mark("(")]) {
                let call = call(from: index + 2)
                guard let name = Self.argument("name", of: call), let package = Self.argument("package", of: call) else { continue }
                products[Self.imported(name)] = (name, package)
            }
            return products
        }

        private var targets: [String: Set<String>] {
            var targets: [String: Set<String>] = [:]
            var depth = 0
            for index in tokens.indices {
                switch tokens[index] {
                case .mark("("), .mark("["), .mark("{"): depth += 1
                case .mark(")"), .mark("]"), .mark("}"): depth -= 1

                case .word("targets") where depth == 1 && tokens[index...].dropFirst().first == .mark(":"):
                    var item = index + 3
                    while item < tokens.count, tokens[item] != .mark("]") {
                        guard let open = tokens[item...].firstIndex(of: .mark("(")) else { break }
                        let call = call(from: open)
                        if let name = Self.argument("name", of: call) { targets[name] = Self.dependencies(of: call) }
                        item = call.endIndex
                        if item < tokens.count, tokens[item] == .mark(",") { item += 1 }
                    }

                default: break
                }
            }
            return targets
        }

        private func call(from open: Int) -> ArraySlice<Token> {
            var depth = 0
            for index in open..<tokens.count {
                switch tokens[index] {
                case .mark("("): depth += 1

                case .mark(")"):
                    depth -= 1
                    if depth == 0 { return tokens[open...index] }

                default: break
                }
            }
            return tokens[open...]
        }

        private static func argument(_ label: String, of call: ArraySlice<Token>) -> String? {
            for index in call.indices where call[index...].starts(with: [.word(label[...]), .mark(":")]) {
                if case .text(let value)? = call[index...].dropFirst(2).first { return value }
            }
            return nil
        }

        private static func dependencies(of call: ArraySlice<Token>) -> Set<String> {
            let opening: [Token] = [.word("dependencies"), .mark(":"), .mark("[")]
            guard let start = call.indices.first(where: { call[$0...].starts(with: opening) }) else { return [] }
            var dependencies: Set<String> = []
            var depth = 0
            for index in call[(start + 2)...].indices {
                switch call[index] {
                case .mark("["), .mark("("): depth += 1
                case .mark("]"), .mark(")"): depth -= 1

                case .text(let name):
                    let before = call[index - 1]
                    let isBare = depth == 1 && (before == .mark("[") || before == .mark(","))
                    let isNamed = depth == 2 && before == .mark(":") && call[index - 2] == .word("name")
                    if isBare || isNamed { dependencies.insert(imported(name)) }

                default: break
                }
                if depth == 0 { break }
            }
            return dependencies
        }
    }
#endif
