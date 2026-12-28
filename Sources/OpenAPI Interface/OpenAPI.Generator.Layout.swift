extension OpenAPI.Generator {

    struct Layout {

        let width: Int

        init(width: Int = 200) {
            self.width = width
        }
    }
}

extension OpenAPI.Generator.Layout {

    private struct Group {
        let open: Int
        let close: Int
    }

    func text(_ text: String) -> String {
        let source = text.split(separator: "\n", omittingEmptySubsequences: false)
        var written: [String] = []
        var hanging: [Int] = []
        for (index, stated) in source.enumerated() {
            let own = stated.prefix { $0 == " " }.count
            let depth = hanging.count
            if let call = hanging.last, !stated.isEmpty, own <= call { hanging.removeLast() }
            let closes = hanging.count < depth && stated.dropFirst(own).hasPrefix(")")
            let steps = closes ? depth : hanging.count
            let line = steps == 0 || stated.isEmpty ? String(stated) : String(repeating: "    ", count: steps) + stated
            guard line.utf8.count >= width else {
                written.append(line)
                continue
            }
            let indent = line.prefix { $0 == " " }.count
            let broken = lines(Array(line.dropFirst(indent)), indent)
            if broken.count == 1, let parts = member(of: line) {
                written += [parts.head, String(repeating: " ", count: indent + 4) + parts.member]
                hanging.append(own)
                continue
            }
            let isCase = broken.count > 1 && line.dropFirst(indent).hasPrefix("case ")
            if isCase, written.last?.dropFirst(indent).hasPrefix("case ") == true { written.append("") }
            written += broken
            let following = source.dropFirst(index + 1).first?.dropFirst(indent) ?? ""
            if isCase, following.hasPrefix("case ") || following.hasPrefix("default") { written.append("") }
        }
        return written.joined(separator: "\n")
    }

    private func member(of line: String) -> (head: String, member: String)? {
        guard line.count > width, line.hasSuffix("("), let dot = line.lastIndex(of: "."), line[..<dot].count <= width else { return nil }
        return (String(line[..<dot]), String(line[dot...]))
    }

    private func lines(_ line: [Character], _ indent: Int) -> [String] {
        let whole = String(repeating: " ", count: indent) + String(line)
        let isList = line.first == "[" && line.last == "]"
        guard indent + line.count + (line.last == "}" || isList ? 1 : 0) > width else { return [whole] }
        let groups = Self.groups(line)
        if let block = groups.last, line[block.open] == "{", line.indices.last == block.close, block.open + 1 < block.close {
            let body = Self.trimmed(line[(block.open + 1)..<block.close])
            return lines(Array(line[...block.open]), indent) + lines(body, indent + 4) + lines(["}"], indent)
        }
        let terms = Self.split(line, at: " && ")
        if terms.count > 1 { return conditions(terms, indent) }
        let lists = groups.filter { line[$0.open] != "{" }
        let sides = Self.split(line, at: ": ")
        let widest = lists.max { $0.close - $0.open < $1.close - $1.open }.flatMap { $0.open + 1 < $0.close ? $0 : nil }
        let isType = widest.map { group in
            line[group.open] == "<" || line[group.open] == "[" && Self.split(Array(line[(group.open + 1)..<group.close]), at: ", ").count == 1
        }
        if sides.count == 2, line.starts(with: "case ") {
            return lines(sides[0] + [":"], indent) + lines(sides[1], indent + 4)
        }
        if sides.count == 2, sides[1].starts(with: ["{", " ", "("]), line.suffix(3) == [" ", "i", "n"] {
            return lines(sides[0] + [":", " ", "{"], indent) + lines(Array(sides[1].dropFirst(2)), indent + 4)
        }
        if sides.count == 2, isType ?? true {
            let isOpen = sides[1].suffix(2) == [" ", "{"]
            let type = isOpen ? Array(sides[1].dropLast(2)) : sides[1]
            let isWhole = isOpen && indent + line.count - 2 <= width
            let head = isWhole ? [String(whole.dropLast(2))] : lines(sides[0] + [":"], indent) + lines(type, indent + 4)
            return isOpen ? head + lines(["{"], indent) : head
        }
        let value = Self.split(line, at: " = ")
        if value.count == 2, line.starts(with: "case ") {
            return lines(value[0] + [" ", "="], indent) + lines(value[1], indent + 4)
        }
        guard var list = widest else { return [whole] }
        let arrow = Self.split(line, at: " -> ")
        if arrow.count == 2, list.open > arrow[0].count {
            guard line.first != ")", let parameters = groups.first, parameters.open + 1 < parameters.close else {
                let isOpen = arrow[1].suffix(2) == [" ", "{"]
                let result = isOpen ? Array(arrow[1].dropLast(2)) : arrow[1]
                return lines(arrow[0], indent) + lines(["-", ">", " "] + result, indent + 4) + (isOpen ? lines(["{"], indent) : [])
            }
            list = parameters
        }
        if line[..<list.open].suffix(6) == ["t", "h", "r", "o", "w", "s"], let parameters = groups.first, parameters.open + 1 < parameters.close {
            list = parameters
        }
        let content = Array(line[(list.open + 1)..<list.close])
        let choices = Self.split(content, at: " || ")
        if choices.count > 1 {
            var written = lines(Array(line[...list.open]) + choices[0], indent)
            for choice in choices.dropFirst() { written += lines(["|", "|", " "] + choice, indent + 4) }
            return written.dropLast() + [(written.last ?? "") + String(line[list.close...])]
        }
        let items = Self.split(content, at: ", ")
        let hasComma = line[list.open] == "[" && items.count > 1
        var written = lines(Array(line[...list.open]), indent)
        var indent = indent
        if written.count == 1, let parts = member(of: written[0]) {
            indent += 4
            written = [parts.head, String(repeating: " ", count: indent) + parts.member]
        }
        for (index, item) in items.enumerated() {
            written += lines(index != items.indices.last || hasComma ? item + [","] : item, indent + 4)
        }
        return written + lines(Array(line[list.close...]), indent)
    }

    private func conditions(_ terms: [[Character]], _ indent: Int) -> [String] {
        let isOpen = terms.last?.suffix(2) == [" ", "{"]
        var written: [String] = []
        for (index, term) in terms.enumerated() {
            let term = isOpen && index == terms.indices.last ? Array(term.dropLast(2)) : term
            written += index == 0 ? lines(term, indent) : lines(["&", "&", " "] + term, indent + 4)
        }
        return isOpen ? written + lines(["{"], indent) : written
    }
}

extension OpenAPI.Generator.Layout {

    private static func groups(_ line: [Character]) -> [Group] {
        var groups: [Group] = []
        var open: [Int] = []
        scan(line) { index, character in
            switch character {
            case "(", "[", "{", "<": open.append(index)

            case ">" where index > 0 && line[index - 1] == "-": return

            case ")", "]", "}", ">":
                guard let start = open.popLast() else { return }
                if open.isEmpty { groups.append(Group(open: start, close: index)) }

            default: break
            }
        }
        return groups
    }

    private static func split(_ line: [Character], at separator: String) -> [[Character]] {
        let separator = Array(separator)
        var parts: [[Character]] = []
        var start = 0
        var depth = 0
        scan(line) { index, character in
            switch character {
            case "(", "[", "{", "<": depth += 1
            case ")", "]", "}": depth = max(0, depth - 1)
            case ">" where index > 0 && line[index - 1] != "-": depth = max(0, depth - 1)
            default: break
            }
            guard depth == 0, index >= start, line[index...].starts(with: separator) else { return }
            parts.append(Array(line[start..<index]))
            start = index + separator.count
        }
        return parts + [Array(line[start...])]
    }

    private static func scan(_ line: [Character], _ visit: (Int, Character) -> Void) {
        var isText = false
        var isEscaped = false
        for (index, character) in line.enumerated() {
            if isEscaped {
                isEscaped = false
            } else if isText, character == "\\" {
                isEscaped = true
            } else if character == "\"" {
                isText.toggle()
            } else if !isText {
                visit(index, character)
            }
        }
    }

    private static func trimmed(_ line: ArraySlice<Character>) -> [Character] {
        Array(line.drop { $0 == " " }.reversed().drop { $0 == " " }.reversed())
    }
}
