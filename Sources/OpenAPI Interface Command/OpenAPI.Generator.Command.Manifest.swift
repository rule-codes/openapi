#if Command
    import OpenAPI_Interface

    extension OpenAPI.Generator.Command {

        struct Manifest {

            private(set) var source: String

            private var tokens: [Token] = []

            private var ranges: [Range<String.Index>] = []
        }
    }

    extension OpenAPI.Generator.Command.Manifest {

        private enum Token: Equatable {
            case word(Substring)
            case text(String)
            case mark(Character)
        }

        init(_ source: String) {
            self.source = source
            var rest = source[...]
            while let character = rest.first {
                let start = rest.startIndex
                var token: Token?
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
                    token = .text(text)
                } else if character.isLetter || character == "_" {
                    let word = rest.prefix { $0.isLetter || $0.isNumber || $0 == "_" }
                    token = .word(word)
                    rest = rest[word.endIndex...]
                } else {
                    if !character.isWhitespace { token = .mark(character) }
                    rest = rest.dropFirst()
                }
                if let token {
                    tokens.append(token)
                    ranges.append(start..<rest.startIndex)
                }
            }
        }

        func fitted(for modules: [OpenAPI.Generator.Output.Module], contracts: String) -> Self {
            var manifest = self
            let isDropped = Self.dropped(beside: Set(modules.map(\.name)), contracts: contracts)
            while let next = manifest.removing(where: isDropped) { manifest = next }
            let written = Self.written(modules)
            for index in modules.indices where manifest.targets[modules[index].name] == nil {
                manifest = manifest.declaring(index, of: modules, written: written)
            }
            for module in modules { manifest = manifest.completing(module, written: written) }
            return manifest
        }

        func changes(for modules: [OpenAPI.Generator.Output.Module], contracts: String) -> [String] {
            let targets = targets
            let products = products
            let current = Set(modules.map(\.name))
            let written = Self.written(modules)
            let isDropped = Self.dropped(beside: current, contracts: contracts)
            var changes = Set(tokens.compactMap { if case .text(let name) = $0, isDropped(name) { name } else { nil } })
                .sorted()
                .map { "take out the target \"\($0)\": remove its declaration and every dependency on it" }
            for module in modules {
                let declared = targets[module.name]
                let missing = Self.imports(of: module).subtracting([Self.imported(module.name)]).subtracting(declared ?? [])
                if declared != nil, missing.isEmpty { continue }
                let entries = missing.sorted().map { name in
                    Self.entry(for: name, written: written, products: products)
                        ?? "the product of the module \(name), with its package and, where it has one, its trait"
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

        private static func written(_ modules: [OpenAPI.Generator.Output.Module]) -> [String: String] {
            Dictionary(modules.map { (imported($0.name), $0.name) }) { first, _ in first }
        }

        private static func entry(
            for module: String,
            written: [String: String],
            products: [String: (name: String, package: String)]
        ) -> String? {
            if let own = written[module] { return ".target(name: \"\(own)\")" }
            return products[module].map { ".product(name: \"\($0.name)\", package: \"\($0.package)\")" }
        }

        private func removing(where isDropped: (String) -> Bool) -> Self? {
            for open in tokens.indices where tokens[open] == .mark("[") {
                let elements = elements(of: open)
                for (position, element) in elements.enumerated() {
                    let name: String? =
                        if element.count == 1, case .text(let text) = tokens[element.lowerBound] {
                            text
                        } else if isDependencyOrDeclaration(element) {
                            Self.argument("name", of: tokens[element])
                        } else {
                            nil
                        }
                    if let name, isDropped(name) { return removing(position, of: elements) }
                }
            }
            return nil
        }

        private func isDependencyOrDeclaration(_ element: ClosedRange<Int>) -> Bool {
            let call = tokens[element]
            return ["target", "testTarget", "executableTarget", "byName"].contains { word in
                call.starts(with: [.mark("."), .word(word[...]), .mark("(")])
            }
        }

        private func removing(_ position: Int, of elements: [ClosedRange<Int>]) -> Self {
            let element = elements[position]
            var start = ranges[element.lowerBound].lowerBound
            var end = ranges[element.upperBound].upperBound
            let next = element.upperBound + 1
            let comma = next < tokens.count && tokens[next] == .mark(",") ? ranges[next].upperBound : nil
            let line = lineStart(of: start)
            if source[line..<start].allSatisfy(\.isWhitespace) {
                end = comma ?? end
                let rest = source[end...].prefix { $0.isWhitespace && !$0.isNewline }
                if source[rest.endIndex...].first?.isNewline == true {
                    start = line
                    end = source.index(after: rest.endIndex)
                }
            } else if position + 1 < elements.count {
                end = ranges[elements[position + 1].lowerBound].lowerBound
            } else if position > 0 {
                start = ranges[elements[position - 1].upperBound].upperBound
            } else {
                end = comma ?? end
            }
            return replacing(start..<end, with: "")
        }

        private func declaring(
            _ index: Int,
            of modules: [OpenAPI.Generator.Output.Module],
            written: [String: String]
        ) -> Self {
            let module = modules[index]
            guard let open = targetsArray else { return self }
            let products = products
            let imports = Self.imports(of: module).subtracting([Self.imported(module.name)])
            guard imports.allSatisfy({ Self.entry(for: $0, written: written, products: products) != nil }) else { return self }
            let elements = elements(of: open)
            let names = elements.map { Self.argument("name", of: tokens[$0]) }
            var position = 0
            if let before = modules[..<index].reversed().lazy.compactMap({ names.firstIndex(of: $0.name) }).first {
                position = before + 1
            } else if let after = modules[(index + 1)...].lazy.compactMap({ names.firstIndex(of: $0.name) }).first {
                position = after
            }
            return inserting(".target(\n    name: \"\(module.name)\",\n    dependencies: []\n)", at: position, of: open)
        }

        private func completing(_ module: OpenAPI.Generator.Output.Module, written: [String: String]) -> Self {
            guard let declared = targets[module.name] else { return self }
            let missing = Self.imports(of: module).subtracting([Self.imported(module.name)]).subtracting(declared)
            let products = products
            let order = missing.sorted { left, right in
                (written[left] == nil ? 1 : 0, products[left]?.name ?? left)
                    < (written[right] == nil ? 1 : 0, products[right]?.name ?? right)
            }
            var manifest = self
            for name in order {
                guard let entry = Self.entry(for: name, written: written, products: products) else { continue }
                manifest = manifest.adding(entry, to: module.name, product: written[name] == nil ? products[name]?.name : nil)
            }
            return manifest
        }

        private func adding(_ entry: String, to target: String, product: String?) -> Self {
            guard let targetsArray,
                let element = elements(of: targetsArray).first(where: { Self.argument("name", of: tokens[$0]) == target })
            else { return self }
            let opening: [Token] = [.word("dependencies"), .mark(":"), .mark("[")]
            guard let start = element.first(where: { tokens[$0...element.upperBound].starts(with: opening) }) else {
                guard let name = element.first(where: { tokens[$0] == .text(target) }) else { return self }
                let end = ranges[name].upperBound
                let manifest = replacing(end..<end, with: ", dependencies: []")
                return manifest.adding(entry, to: target, product: product)
            }
            let isProduct = product != nil
            let added = product ?? Self(entry).tokens.lazy.compactMap { if case .text(let name) = $0 { name } else { nil } }.first ?? ""
            let position = elements(of: start + 2).firstIndex { element in
                let isOther = tokens[element].starts(with: [.mark("."), .word("product")])
                guard isOther == isProduct else { return isOther }
                guard let name = Self.argument("name", of: tokens[element]) else { return false }
                return name > added
            }
            return inserting(entry, at: position ?? elements(of: start + 2).count, of: start + 2)
        }

        private func inserting(_ entry: String, at position: Int, of open: Int) -> Self {
            let elements = elements(of: open)
            let close = (elements.last?.upperBound).map { tokens[($0 + 1)...].firstIndex(of: .mark("]")) } ?? open + 1
            guard let close, close < tokens.count else { return self }
            let inside = ranges[open].upperBound..<ranges[close].lowerBound
            let outer = indentation(of: ranges[open].lowerBound)
            if elements.isEmpty {
                let inner = outer + "    "
                return replacing(inside, with: "\n\(Self.indented(entry, by: inner)),\n\(outer)")
            }
            let isMultiline = source[inside].contains { $0.isNewline }
            guard position == elements.count, let last = elements.last else {
                let start = ranges[elements[position].lowerBound].lowerBound
                guard isMultiline else { return replacing(start..<start, with: "\(entry), ") }
                let line = lineStart(of: start)
                return replacing(line..<line, with: "\(Self.indented(entry, by: indentation(of: start))),\n")
            }
            let end = ranges[last.upperBound].upperBound
            guard isMultiline else { return replacing(end..<end, with: ", \(entry)") }
            let inner = Self.indented(entry, by: indentation(of: ranges[last.lowerBound].lowerBound))
            let next = last.upperBound + 1
            guard tokens[next] == .mark(",") else { return replacing(end..<end, with: ",\n\(inner)") }
            let after = ranges[next].upperBound
            return replacing(after..<after, with: "\n\(inner),")
        }

        private static func indented(_ text: String, by indentation: String) -> String {
            text.split(separator: "\n").map { indentation + $0 }.joined(separator: "\n")
        }

        private func lineStart(of index: String.Index) -> String.Index {
            source[..<index].lastIndex { $0.isNewline }.map { source.index(after: $0) } ?? source.startIndex
        }

        private func indentation(of index: String.Index) -> String {
            String(source[lineStart(of: index)...].prefix { $0 == " " || $0 == "\t" })
        }

        private func replacing(_ range: Range<String.Index>, with text: String) -> Self {
            var source = source
            source.replaceSubrange(range, with: text)
            return Self(source)
        }

        private func elements(of open: Int) -> [ClosedRange<Int>] {
            var elements: [ClosedRange<Int>] = []
            var depth = 0
            var start = open + 1
            for index in (open + 1)..<tokens.count {
                switch tokens[index] {
                case .mark("("), .mark("["), .mark("{"): depth += 1

                case .mark(")"), .mark("]"), .mark("}"):
                    if depth == 0 {
                        if start < index { elements.append(start...(index - 1)) }
                        return elements
                    }
                    depth -= 1

                case .mark(",") where depth == 0:
                    if start < index { elements.append(start...(index - 1)) }
                    start = index + 1

                default: break
                }
            }
            return elements
        }

        private var targetsArray: Int? {
            var depth = 0
            for index in tokens.indices {
                switch tokens[index] {
                case .mark("("), .mark("["), .mark("{"): depth += 1
                case .mark(")"), .mark("]"), .mark("}"): depth -= 1

                case .word("targets") where depth == 1 && tokens[index...].dropFirst().first == .mark(":"):
                    return index + 2 < tokens.count && tokens[index + 2] == .mark("[") ? index + 2 : nil

                default: break
                }
            }
            return nil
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
            guard let targetsArray else { return targets }
            for element in elements(of: targetsArray) {
                let call = tokens[element]
                if let name = Self.argument("name", of: call) { targets[name] = Self.dependencies(of: call) }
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
