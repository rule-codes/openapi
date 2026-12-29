extension OpenAPI.Generator.Types {

    private static let hidden = "\"hidden\""

    mutating func conceal(_ parameters: [Parameter], in type: String) {
        guard parameters.contains(where: \.isSensitive) else { return }
        let children = parameters.map { parameter in
            let value = Name.member(parameter.label)
            let shown =
                if !parameter.isSensitive {
                    "\(value) as Any"
                } else if parameter.type.hasSuffix("?") {
                    "\(value).map { _ in \(Self.hidden) } as Any"
                } else {
                    Self.hidden
                }
            return "                \(Name.literal(parameter.label.substituting("`", with: ""))): \(shown)"
        }
        let list = children.joined(separator: ",\n") + (children.count > 1 ? ",\n" : "\n")
        mirror(type, "        Swift.Mirror(\n            self,\n            children: [\n\(list)            ],\n            displayStyle: .struct\n        )\n")
    }

    mutating func conceal(_ members: [Member], isOpen: Bool, in type: String) {
        guard members.contains(where: \.isSensitive) else { return }
        var text = "        switch self {\n"
        for member in members {
            let name = Name.escaped(member.name)
            text +=
                member.isSensitive
                ? "        case .\(name): Swift.Mirror(self, children: [\(Name.literal(member.name)): \(Self.hidden)], displayStyle: .enum)\n"
                : "        case .\(name)(let value): Swift.Mirror(self, children: [\(Name.literal(member.name)): value as Any], displayStyle: .enum)\n"
        }
        if isOpen { text += "        case .other: Swift.Mirror(self, children: [\"other\": \(Self.hidden)], displayStyle: .enum)\n" }
        mirror(type, text + "        }\n")
    }

    private mutating func mirror(_ type: String, _ text: String) {
        conform(type, to: "Swift.CustomReflectable", "    public var customMirror: Swift.Mirror {\n\(text)    }\n")
    }
}
