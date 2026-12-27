import GraphQL

extension OpenAPI.Generator.Queries {

    var documentation: String {
        var lines = ["# \(profile.namespace) over GraphQL", ""]
        lines += ["Written by the generator from the vendor's schema. The descriptions and the directives are the vendor's.", ""]
        if let text = schema.root.description { lines += [text, ""] }
        let own = schema.directives.filter { !Self.known.contains($0.name) }
        if !own.isEmpty {
            lines += ["## Directives", ""]
            for directive in own { lines += Self.entry("`@\(directive.name)`", directive.description, directive.directives, directive.arguments) }
            lines.append("")
        }
        for (kind, title) in [(GraphQL.Operation.Kind.query, "Queries"), (.mutation, "Mutations")] {
            let entries = described.filter { $0.kind == kind }
            guard !entries.isEmpty else { continue }
            lines += ["## \(title)", ""]
            for entry in entries {
                lines += ["### `\(entry.call)`", ""]
                lines += Self.block("Gives `\(entry.field.type)`.", entry.field.description, entry.field.directives)
                lines += entry.field.arguments.flatMap(Self.item)
                if !entry.field.arguments.isEmpty { lines.append("") }
            }
        }
        lines += ["## Types", ""]
        for type in schema.types where !GraphQL.Schema.scalars.contains(type.name) && !isRoot(type) {
            lines += ["### `\(names[type.name] ?? type.name)`", ""]
            lines += Self.block(kind(of: type), type.description, type.directives)
            var items: [String] = []
            switch type.kind {
            case .scalar, .union: break

            case .object(let object), .interface(let object):
                for field in object.fields { items += Self.entry("`\(field.name)`: `\(field.type)`", field.description, field.directives, field.arguments) }

            case .enumeration(let cases):
                for value in cases { items += Self.entry("`\(value.name)`", value.description, value.directives, []) }

            case .input(let inputs): items = inputs.flatMap(Self.item)
            }
            if !items.isEmpty { lines += items + [""] }
        }
        if !left.isEmpty {
            lines += ["## Left out", ""]
            lines += left.map { "- \($0.name): \($0.element)." } + [""]
        }
        return lines.joined(separator: "\n")
    }

    private static let known: Set<String> = ["deprecated", "include", "oneOf", "skip", "specifiedBy"]

    private func isRoot(_ type: GraphQL.Definition.Named) -> Bool { schema.root.operations.contains { $0.type == type.name } }

    private func kind(of type: GraphQL.Definition.Named) -> String {
        switch type.kind {
        case .scalar: "A scalar."
        case .object(let object): "A type" + Self.implemented(object.interfaces) + "."
        case .interface(let object): "An interface" + Self.implemented(object.interfaces) + "."
        case .union(let members): "One of " + members.map { "`\($0)`" }.joined(separator: ", ") + "."
        case .enumeration: "An enumeration."
        case .input: type.directives.contains { $0.name == "oneOf" } ? "An input that holds exactly one of these." : "An input."
        }
    }

    private static func implemented(_ interfaces: [String]) -> String {
        interfaces.isEmpty ? "" : " that is also " + interfaces.map { "`\($0)`" }.joined(separator: ", ")
    }

    private static func block(_ opening: String, _ description: String?, _ directives: [GraphQL.Directive]) -> [String] {
        ([opening] + [description].compactMap(\.self) + notes(directives)).flatMap { [$0, ""] }
    }

    private static func notes(_ directives: [GraphQL.Directive]) -> [String] {
        directives.map { directive in
            guard directive.name == "deprecated" else { return "Directive: `\(directive)`." }
            return "Deprecated" + (directive["reason"]?.text.map { ": \($0)" } ?? ".")
        }
    }

    private static func item(_ input: GraphQL.Definition.Input) -> [String] {
        let initial = input.initial.map { ", `\($0)` where it is left out" } ?? ""
        return entry("`\(input.name)`: `\(input.type)`\(initial)", input.description, input.directives, [])
    }

    private static func entry(
        _ opening: String,
        _ description: String?,
        _ directives: [GraphQL.Directive],
        _ arguments: [GraphQL.Definition.Input]
    ) -> [String] {
        let texts = ([description].compactMap(\.self) + notes(directives)).map { $0.split(whereSeparator: \.isNewline).joined(separator: " ") }
        let line = "- \(opening)" + (texts.isEmpty ? "" : ". " + texts.joined(separator: " "))
        return [line] + arguments.flatMap(item).map { "  \($0)" }
    }
}
