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

    func argument(of value: String) -> String { "\(Name.argument(label)): \(value).\(label)" }
}
