extension OpenAPI.Generator.Route.Stream {

    struct Mark {

        let name: String

        let value: IETF.RFC.`8259`.Value

        let whole: IETF.RFC.`8259`.Value?

        let isQuery: Bool

        let isStandard: Bool
    }
}

extension OpenAPI.Generator.Route.Stream.Mark {

    private static let usual = "stream"

    init?(
        _ stated: OpenAPI.Generator.Profile.Stream.Mark?,
        _ parameters: [OpenAPI.Parameter],
        _ body: OpenAPI.Map<OpenAPI.Media>,
        _ schemas: inout OpenAPI.Generator.Schemas
    ) throws(OpenAPI.Error) {
        let name = stated?.property ?? Self.usual
        var held: JSON_Schema?
        var isQuery = false
        if let parameter = parameters.first(where: { $0.place == .query && $0.name == name }) {
            held = parameter.schema
            isQuery = true
        } else {
            for (_, media) in body where held == nil {
                held = try media.schema.flatMap { schema throws(OpenAPI.Error) in try schemas.shape(schema).properties[name] }
            }
        }
        guard let held else { return nil }
        if let value = stated?.value {
            self.init(name: name, value: .string(value), whole: nil, isQuery: isQuery, isStandard: false)
            return
        }
        guard try schemas.isFlag(held) else { return nil }
        let isStandard = try schemas.standard(held)?.bool == true
        self.init(name: name, value: .bool(true), whole: .bool(false), isQuery: isQuery, isStandard: isStandard)
    }

    var fixed: (name: String, value: String) { (name, Self.text(value)) }

    var fixedWhole: (name: String, value: String)? { whole.flatMap { isStandard ? (name, Self.text($0)) : nil } }

    func marked(_ part: String, streams: Bool) -> String {
        guard !isQuery, part.hasSuffix(")"), let value = streams ? value : whole else { return part }
        let name = OpenAPI.Generator.Name.literal(name)
        let opened = part.dropLast()
        if part.hasPrefix("HTTP.Body.form(") { return "\(opened), marks: [\(name): \(OpenAPI.Generator.Name.literal(Self.text(value)))])" }
        if part.hasPrefix("HTTP.Body.multipart(") { return "\(opened), marking: \(name), as: \(OpenAPI.Generator.Name.literal(Self.text(value))))" }
        guard part.hasPrefix("HTTP.Body.json(") else { return part }
        return "\(opened), marking: \(name), as: \(OpenAPI.Generator.Name.constant(value)))"
    }

    private static func text(_ value: IETF.RFC.`8259`.Value) -> String { value.string ?? "\(value.bool == true)" }
}
