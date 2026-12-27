extension OpenAPI.Generator.Types {

    struct Parameter {

        let label: String

        let type: String

        var initial = ""

        var isSensitive = false
    }
}

extension OpenAPI.Generator.Types.Parameter {

    private typealias Name = OpenAPI.Generator.Name

    var declaration: String { "\(Name.parameter(label)): \(type)\(initial)" }

    var property: String { "\(label): \(type)" }

    var assignment: String { "self.\(label) = \(Name.local(label))" }

    var argument: String { "\(Name.argument(label)): \(Name.local(label))" }

    func unwrapped(from wrapper: String) -> Self {
        let isOptional = type.hasSuffix("?")
        let held = type.dropFirst(wrapper.count + 1).dropLast(isOptional ? 2 : 1)
        return Self(label: label, type: held + (isOptional ? "?" : ""), initial: initial, isSensitive: isSensitive)
    }

    func argument(of value: String) -> String { "\(Name.argument(label)): \(value).\(label)" }
}
