extension OpenAPI.Generator.Name {

    enum Clash {}
}

extension OpenAPI.Generator.Name.Clash {

    static let everywhere: Set<String> = ["Self", "Type", "Protocol", "Swift"]

    static func types(of namespace: String) -> Set<String> {
        everywhere.union(["API", "Path", "Failure"]).union(first(of: namespace))
    }

    static func nested(in holder: String, _ encoding: OpenAPI.Generator.Encoding) -> Set<String> {
        everywhere.union(declared(by: encoding)).union(first(of: holder)).union(holder.split(separator: ".").suffix(1).map(String.init))
    }

    static func declared(by encoding: OpenAPI.Generator.Encoding) -> Set<String> {
        encoding == .json ? ["Coder", "Codec"] : encoding == .xml ? [] : ["Fields"]
    }

    static func cases(_ encoding: OpenAPI.Generator.Encoding) -> Set<String> {
        [encoding == .json ? "coder" : encoding == .xml ? "markup" : "fields"]
    }

    static func first(of name: String) -> [String] { name.split(separator: ".").prefix(1).map(String.init) }
}

extension OpenAPI.Generator.Name.Clash {

    private static let derived: Set<String> = ["call", "coproduct", "embedding", "model", "offered", "product", "structure"]

    private static let members: Set<String> = ["cases", "embed", "folds", "prisms", "product"]

    private static let declared: Set<String> = ["self", "type", "protocol", "swift", "interface", "router"]

    private static let primary: Set<String> = ["application", "failure", "input", "output", "primary"]

    static func areas(besideRun: Bool) -> Set<String> {
        derived.union(members).union(declared).union(besideRun ? primary : [])
    }

    static func calls(besideRun: Bool) -> Set<String> {
        areas(besideRun: besideRun).union(["any"]).union(besideRun ? ["request"] : [])
    }
}
