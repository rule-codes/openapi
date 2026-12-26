extension OpenAPI.Generator {

    struct Circles {

        private var held: [String: Set<String>] = [:]
    }
}

extension OpenAPI.Generator.Circles {

    init(_ texts: [String]) {
        for text in texts {
            var holder = ""
            var type = ""
            for line in text.split(separator: "\n") {
                if line.hasPrefix("extension ") {
                    holder = String(line.dropFirst("extension ".count).prefix { $0 != ":" && $0 != " " })
                    type = holder
                } else if let range = line.firstRange(of: "public struct ") {
                    type = "\(holder).\(line[range.upperBound...].prefix { $0.isLetter || $0.isNumber || $0 == "_" })"
                } else if let property = Self.property(line) {
                    held[type, default: []].formUnion(Self.names(property))
                }
            }
        }
    }

    func reaches(_ type: String) -> Bool {
        var open: Set<String> = []
        var done: Set<String> = []
        return Self.names(type).contains { closes($0, &open, &done) }
    }

    private func closes(_ type: String, _ open: inout Set<String>, _ done: inout Set<String>) -> Bool {
        if done.contains(type) { return false }
        guard open.insert(type).inserted else { return true }
        let isClosed = (held[type] ?? []).contains { closes($0, &open, &done) }
        open.remove(type)
        done.insert(type)
        return isClosed
    }

    private static func property(_ line: Substring) -> Substring? {
        guard !line.hasSuffix("}"), let start = line.firstRange(of: "public var ") ?? line.firstRange(of: "public let ") else { return nil }
        return line[start.upperBound...].firstRange(of: ": ").map { line[$0.upperBound...] }
    }

    private static let boxes = ["Indirect", "Expandable", "Looped", "Nested"]

    private static func names(_ type: some StringProtocol) -> [String] {
        var names: [String] = []
        var name = ""
        var boxed = 0
        for character in "\(type) " {
            if character.isLetter || character.isNumber || character == "_" || character == "." {
                name.append(character)
                continue
            }
            if character == "<", boxed > 0 || boxes.contains(where: { name.hasSuffix(".\($0)") }) {
                boxed += 1
            } else if character == ">", boxed > 0 {
                boxed -= 1
            } else if boxed == 0, name.contains(".") {
                names.append(name)
            }
            name = ""
        }
        return names
    }
}
