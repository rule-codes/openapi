extension OpenAPI.Generator {

    struct Layout {

        let width: Int

        init(width: Int = 200) {
            self.width = width
        }
    }
}

extension OpenAPI.Generator.Layout {

    private typealias Line = ArraySlice<Character>

    private struct Group {
        let head: Line
        let open: Character
        let content: Line
        let close: Character
        let rest: Line
    }

    fileprivate struct Reader {
        private var isArrow = false
        private var open: [Character] = []
        private var isText = false
        private var isEscaped = false
    }

    private static let step = "    "

    func text(_ text: String) -> String {
        var source = ArraySlice(text.split(separator: "\n", omittingEmptySubsequences: false))
        var written: [String] = []
        var hanging: [Int] = []
        while let stated = source.popFirst() {
            let own = stated.prefix { $0 == " " }.count
            let depth = hanging.count
            if let call = hanging.last, !stated.isEmpty, own <= call { hanging.removeLast() }
            let closes = hanging.count < depth && stated.dropFirst(own).hasPrefix(")")
            let steps = closes ? depth : hanging.count
            let line = steps == 0 || stated.isEmpty ? String(stated) : String(repeating: Self.step, count: steps) + stated
            guard line.utf8.count >= width else {
                written.append(line)
                continue
            }
            let indent = String(line.prefix { $0 == " " })
            let broken = lines(Line(line.dropFirst(indent.count)), indent)
            if broken.count == 1, let parts = member(of: line) {
                written += [parts.head, indent + Self.step + parts.member]
                hanging.append(own)
                continue
            }
            let isCase = broken.count > 1 && line.dropFirst(indent.count).hasPrefix("case ")
            if isCase, written.last?.dropFirst(indent.count).hasPrefix("case ") == true { written.append("") }
            written += broken
            let following = source.first?.dropFirst(indent.count) ?? ""
            if isCase, following.hasPrefix("case ") || following.hasPrefix("default") { written.append("") }
        }
        return written.joined(separator: "\n")
    }

    private func member(of line: String) -> (head: String, member: String)? {
        guard line.count > width, line.hasSuffix("("), let halves = OpenAPI.Generator.Halves(line, atLast: "."), halves.before.count <= width
        else { return nil }
        return (String(halves.before), "." + halves.after)
    }

    private func path(_ line: Line, _ start: String) -> (head: String, member: String)? {
        guard line.allSatisfy({ $0.isLetter || $0.isNumber || "._`,".contains($0) }),
            let halves = OpenAPI.Generator.Halves(String(line), atLast: "."), start.count + halves.before.count <= width
        else { return nil }
        return (String(halves.before), "." + halves.after)
    }

    private func lines(_ line: Line, _ indent: String) -> [String] {
        let whole = indent + String(line)
        guard whole.utf8.count >= width else { return [whole] }
        let isList = line.first == "[" && line.last == "]"
        let isClosed = line.last == "}" || isList
        guard whole.count > width || isClosed && whole.count == width else { return [whole] }
        let deeper = indent + Self.step
        let groups = Self.groups(line)
        if let block = groups.last, block.open == "{", block.rest.isEmpty, !block.content.isEmpty {
            return lines(block.head + ["{"], indent) + lines(Self.trimmed(block.content), deeper) + lines(["}"], indent)
        }
        let terms = Self.split(line, at: " && ")
        if terms.count > 1 { return conditions(terms, indent) }
        let widest = groups.lazy.filter { $0.open != "{" }.max { $0.content.count < $1.content.count }.flatMap { $0.content.isEmpty ? nil : $0 }
        let isType = widest.map { $0.open == "<" || $0.open == "[" && Self.split($0.content, at: ", ").count == 1 }
        if let (name, side) = Self.pair(line, at: ": ") {
            if line.starts(with: "case ") { return lines(name + [":"], indent) + lines(side, deeper) }
            if side.starts(with: "{ ("), line.suffix(3).elementsEqual(" in") {
                return lines(name + ": {", indent) + lines(side.dropFirst(2), deeper)
            }
            if isType ?? true {
                guard side.suffix(2).elementsEqual(" {") else { return lines(name + [":"], indent) + lines(side, deeper) }
                let head = String(whole.dropLast(2))
                return (head.count <= width ? [head] : lines(name + [":"], indent) + lines(side.dropLast(2), deeper)) + lines(["{"], indent)
            }
        }
        if let (name, value) = Self.pair(line, at: " = "), line.starts(with: "case ") {
            return lines(name + " =", indent) + lines(value, deeper)
        }
        guard var list = widest else {
            guard let parts = path(line, indent) else { return [whole] }
            return [indent + parts.head, indent + parts.member]
        }
        let parameters = groups.first.flatMap { $0.content.isEmpty ? nil : $0 }
        if let (call, result) = Self.pair(line, at: " -> "), list.head.count > call.count {
            guard line.first != ")", let parameters else {
                let isOpen = result.suffix(2).elementsEqual(" {")
                return lines(call, indent) + lines("-> " + (isOpen ? result.dropLast(2) : result), deeper) + (isOpen ? lines(["{"], indent) : [])
            }
            list = parameters
        }
        if list.head.suffix(6).elementsEqual("throws"), let parameters { list = parameters }
        let choices = Self.split(list.content, at: " || ")
        if choices.count > 1 { return self.choices(choices, of: list, indent) }
        return items(of: list, indent)
    }

    private func choices(_ choices: [Line], of list: Group, _ indent: String) -> [String] {
        var written: [String] = []
        for choice in choices {
            written += written.isEmpty ? lines(list.head + [list.open] + choice, indent) : lines("|| " + choice, indent + Self.step)
        }
        if let last = written.popLast() { written.append(last + String([list.close] + list.rest)) }
        return written
    }

    private func items(of list: Group, _ indent: String) -> [String] {
        if list.open == "[", indent.count + Self.step.count + list.content.count > width, let parts = path(list.content, indent + String(list.head) + "[") {
            return [indent + String(list.head) + "[" + parts.head, indent + parts.member + String([list.close] + list.rest)]
        }
        var items = ArraySlice(Self.split(list.content, at: ", "))
        let hasComma = list.open == "[" && items.count > 1
        var written = lines(list.head + [list.open], indent)
        var indent = indent
        if written.count == 1, let parts = written.first.flatMap(member) {
            indent += Self.step
            written = [parts.head, indent + parts.member]
        }
        while let item = items.popFirst() {
            written += lines(items.isEmpty && !hasComma ? item : item + [","], indent + Self.step)
        }
        return written + lines([list.close] + list.rest, indent)
    }

    private func conditions(_ terms: [Line], _ indent: String) -> [String] {
        let isOpen = terms.last?.suffix(2).elementsEqual(" {") == true
        var terms = terms[...]
        var written: [String] = []
        while let term = terms.popFirst() {
            let term = isOpen && terms.isEmpty ? term.dropLast(2) : term
            written += written.isEmpty ? lines(term, indent) : lines("&& " + term, indent + Self.step)
        }
        return isOpen ? written + lines(["{"], indent) : written
    }
}

extension OpenAPI.Generator.Layout.Reader {

    fileprivate var isOutside: Bool { open.isEmpty && !isText }

    fileprivate mutating func read(_ character: Character) {
        guard !isText else {
            if isEscaped { isEscaped = false } else if character == "\\" { isEscaped = true } else if character == "\"" { isText = false }
            return
        }
        let wasArrow = isArrow
        isArrow = false
        switch character {
        case "\"": isText = true
        case "-": isArrow = true
        case "(", "[", "{", "<": open.append(character)
        case ")", "]", "}": _ = open.popLast()
        case ">" where !wasArrow: _ = open.popLast()
        default: break
        }
    }
}

extension OpenAPI.Generator.Layout {

    private static func groups(_ line: Line) -> [Group] {
        var groups: [Group] = []
        var reader = Reader()
        var rest = line
        var opened: (head: Line, open: Character, content: Line)?
        while let character = rest.popFirst() {
            let wasOutside = reader.isOutside
            reader.read(character)
            guard reader.isOutside != wasOutside, character != "\"" else { continue }
            if let (head, open, content) = opened {
                groups.append(Group(head: head, open: open, content: content.dropLast(rest.count).dropLast(), close: character, rest: rest))
                opened = nil
            } else {
                opened = (line.dropLast(rest.count).dropLast(), character, rest)
            }
        }
        return groups
    }

    private static func split(_ line: Line, at separator: String) -> [Line] {
        let ending = Array(separator.dropFirst())
        var parts: [Line] = []
        var reader = Reader()
        var part = line
        var rest = line
        while let character = rest.popFirst() {
            if reader.isOutside, character == separator.first, rest.starts(with: ending) {
                parts.append(part.dropLast(rest.count).dropLast())
                rest = rest.dropFirst(ending.count)
                part = rest
            } else {
                reader.read(character)
            }
        }
        return parts + [part]
    }

    private static func pair(_ line: Line, at separator: String) -> (Line, Line)? {
        let sides = split(line, at: separator)
        guard sides.count == 2, let first = sides.first, let last = sides.last else { return nil }
        return (first, last)
    }

    private static func trimmed(_ line: Line) -> Line {
        var line = line.drop { $0 == " " }
        while line.last == " " { line = line.dropLast() }
        return line
    }
}
