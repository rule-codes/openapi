extension OpenAPI.Generator {

    public struct Profile: Sendable, Hashable {

        public var namespace: String

        public var module: String?

        public var outer: String?

        public var root: OpenAPI.Path

        public var spelling: Spelling

        public var operations: OpenAPI.Map<String>

        public var steps: OpenAPI.Map<String>

        public var types: OpenAPI.Map<String>

        public var properties: OpenAPI.Map<String>

        public var records: [String]

        public var values: OpenAPI.Map<OpenAPI.Map<[String]>>

        public var also: [String]

        public var renames: OpenAPI.Map<OpenAPI.Map<String>>

        public var omitted: [String]

        public var reserved: [String]

        public var addresses: [String]

        public var corrections: IETF.RFC.`8259`.Value?

        public var placeholders: [String]

        public var formats: OpenAPI.Map<OpenAPI.Map<String>>

        public var formatTypes: OpenAPI.Map<FormatType>

        public var streams: OpenAPI.Map<Stream>

        public var arguments: Bool

        public init(
            namespace: String,
            module: String? = nil,
            outer: String? = nil,
            root: OpenAPI.Path = OpenAPI.Path([]),
            spelling: Spelling = Spelling(),
            operations: OpenAPI.Map<String> = [:],
            steps: OpenAPI.Map<String> = [:],
            types: OpenAPI.Map<String> = [:],
            properties: OpenAPI.Map<String> = [:],
            records: [String] = [],
            values: OpenAPI.Map<OpenAPI.Map<[String]>> = [:],
            also: [String] = [],
            renames: OpenAPI.Map<OpenAPI.Map<String>> = [:],
            omitted: [String] = [],
            reserved: [String] = [],
            addresses: [String] = [],
            corrections: IETF.RFC.`8259`.Value? = nil,
            placeholders: [String] = [],
            formats: OpenAPI.Map<OpenAPI.Map<String>> = [:],
            formatTypes: OpenAPI.Map<FormatType> = [:],
            streams: OpenAPI.Map<Stream> = [:],
            arguments: Bool = false
        ) {
            self.namespace = namespace
            self.module = module
            self.outer = outer
            self.root = root
            self.spelling = spelling
            self.operations = operations
            self.steps = steps
            self.types = types
            self.properties = properties
            self.records = records
            self.values = values
            self.also = also
            self.renames = renames
            self.omitted = omitted
            self.reserved = reserved
            self.addresses = addresses
            self.corrections = corrections
            self.placeholders = placeholders
            self.formats = formats
            self.formatTypes = formatTypes
            self.streams = streams
            self.arguments = arguments
        }
    }
}

extension OpenAPI.Generator.Profile {

    public init(_ value: IETF.RFC.`8259`.Value) throws(OpenAPI.Error) {
        let location = JSON_Schema.Location()
        var namespace: String?
        var profile = Self(namespace: "")
        for (name, member) in try OpenAPI.Map(members: value, at: location) {
            let place = location.appending(name)
            switch name {
            case "namespace": namespace = try member.text(at: place)
            case "module": profile.module = try member.text(at: place)
            case "outer": profile.outer = try member.text(at: place)
            case "root": profile.root = try Self.path(member, at: place)
            case "spelling": profile.spelling = try Spelling(member, at: place)
            case "operations": profile.operations = try OpenAPI.Map(texts: member, at: place)
            case "steps": profile.steps = try OpenAPI.Map(texts: member, at: place)
            case "types": profile.types = try OpenAPI.Map(texts: member, at: place)
            case "properties": profile.properties = try OpenAPI.Map(texts: member, at: place)
            case "values": profile.values = try Self.values(member, at: place)
            case "records": profile.records = try member.texts(at: place)
            case "also": profile.also = try member.texts(at: place)

            case "renames":
                for (file, names) in try OpenAPI.Map(members: member, at: place) {
                    profile.renames[file] = try OpenAPI.Map(texts: names, at: place.appending(file))
                }

            case "omitted": profile.omitted = try member.texts(at: place)
            case "placeholders": profile.placeholders = try member.texts(at: place)
            case "reserved": profile.reserved = try member.texts(at: place)
            case "addresses": profile.addresses = try member.texts(at: place)

            case "arguments":
                guard let isAsked = member.bool else { throw .unexpected(member, at: place) }
                profile.arguments = isAsked

            case "corrections":
                guard member.object != nil else { throw .unexpected(member, at: place) }
                profile.corrections = member

            case "formats": profile.formats = try Self.formats(member, at: place)

            case "formatTypes":
                for (format, stated) in try OpenAPI.Map(members: member, at: place) {
                    profile.formatTypes[format] = try FormatType(stated, at: place.appending(format))
                }

            case "streams":
                for (operation, stated) in try OpenAPI.Map(members: member, at: place) {
                    profile.streams[operation] = try Stream(stated, at: place.appending(operation))
                }

            default: throw .unexpected(member, at: place)
            }
        }
        guard let namespace else { throw .missing("namespace", at: location) }
        profile.namespace = namespace
        self = profile
    }

    private static func path(
        _ value: IETF.RFC.`8259`.Value,
        at location: JSON_Schema.Location
    ) throws(OpenAPI.Error) -> OpenAPI.Path {
        guard let path = OpenAPI.Path(try value.text(at: location)) else { throw .unexpected(value, at: location) }
        return path
    }

    private static func formats(
        _ value: IETF.RFC.`8259`.Value,
        at location: JSON_Schema.Location
    ) throws(OpenAPI.Error) -> OpenAPI.Map<OpenAPI.Map<String>> {
        var formats: OpenAPI.Map<OpenAPI.Map<String>> = [:]
        for (schema, properties) in try OpenAPI.Map(members: value, at: location) {
            formats[schema] = try OpenAPI.Map(texts: properties, at: location.appending(schema))
        }
        return formats
    }

    private static func values(
        _ value: IETF.RFC.`8259`.Value,
        at location: JSON_Schema.Location
    ) throws(OpenAPI.Error) -> OpenAPI.Map<OpenAPI.Map<[String]>> {
        var values: OpenAPI.Map<OpenAPI.Map<[String]>> = [:]
        for (schema, properties) in try OpenAPI.Map(members: value, at: location) {
            let place = location.appending(schema)
            var told: OpenAPI.Map<[String]> = [:]
            for (property, list) in try OpenAPI.Map(members: properties, at: place) {
                told[property] = try list.texts(at: place.appending(property))
            }
            values[schema] = told
        }
        return values
    }
}
