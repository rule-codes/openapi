extension OpenAPI.Generator.Profile {

    public struct Queries: Sendable, Hashable {

        public var schema: String

        public var path: OpenAPI.Path

        public var scalars: OpenAPI.Map<JSON_Schema>

        public init(schema: String, path: OpenAPI.Path, scalars: OpenAPI.Map<JSON_Schema> = [:]) {
            self.schema = schema
            self.path = path
            self.scalars = scalars
        }
    }
}

extension OpenAPI.Generator.Profile.Queries {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var schema: String?
        var path: OpenAPI.Path?
        var scalars: OpenAPI.Map<JSON_Schema> = [:]
        for (name, member) in try OpenAPI.Map(members: value, at: location) {
            let place = location.appending(name)
            switch name {
            case "schema": schema = try member.text(at: place)

            case "path":
                path = OpenAPI.Path(try member.text(at: place))
                if path == nil { throw .unexpected(member, at: place) }

            case "scalars":
                for (scalar, stated) in try OpenAPI.Map(members: member, at: place) {
                    scalars[scalar] = try JSON_Schema(stated, at: place.appending(scalar))
                }

            default: throw .unexpected(member, at: place)
            }
        }
        guard let schema else { throw .missing("schema", at: location) }
        guard let path else { throw .missing("path", at: location) }
        self.init(schema: schema, path: path, scalars: scalars)
    }
}
