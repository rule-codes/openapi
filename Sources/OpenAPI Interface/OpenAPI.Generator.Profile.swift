public import Path
import Product_Macro

extension OpenAPI.Generator {

    @Memberwise
    public struct Profile: Sendable, Hashable {

        public var namespace: String

        public var module: String?

        public var outer: String?

        public var typesModule: String?

        public var root: OpenAPI.Path = OpenAPI.Path([])
        public var outside: [OpenAPI.Path] = []

        public var spelling: Spelling = Spelling()

        public var operations: OpenAPI.Map<String> = [:]

        public var steps: OpenAPI.Map<String> = [:]

        public var types: OpenAPI.Map<String> = [:]

        public var prefixes: OpenAPI.Map<String> = [:]

        public var properties: OpenAPI.Map<String> = [:]

        public var records: [String] = []

        public var values: OpenAPI.Map<OpenAPI.Map<[String]>> = [:]

        public var description: Path?

        public var also: [String] = []

        public var copies: OpenAPI.Map<Path> = [:]

        public var paths: OpenAPI.Map<String> = [:]

        public var parameters: IETF.RFC.`8259`.Value?

        public var headers: IETF.RFC.`8259`.Value?

        public var renames: OpenAPI.Map<OpenAPI.Map<String>> = [:]

        public var fileCorrections: OpenAPI.Map<IETF.RFC.`8259`.Value> = [:]

        public var omitted: [String] = []

        public var reserved: [String] = []

        public var addresses: [String] = []

        public var corrections: IETF.RFC.`8259`.Value?

        public var integers: [JSON_Schema.Location] = []

        public var decimals: [JSON_Schema.Location] = []

        public var placeholders: [String] = []

        public var anonymized: Bool = false

        public var formats: OpenAPI.Map<OpenAPI.Map<String>> = [:]

        public var deprecations: OpenAPI.Map<OpenAPI.Map<String>> = [:]

        public var formatTypes: OpenAPI.Map<FormatType> = [:]

        public var streams: OpenAPI.Map<Stream> = [:]

        public var accepts: String?

        public var arguments: Bool = false

        public var shared: Bool = false

        public var directions: Bool = false

        public var typesShare: Int = 100

        public var contractsShare: Int = 100

        public var files: Int = 600

        public var queries: Queries?

        public var wsdl: Service?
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
            case "typesModule": profile.typesModule = try member.text(at: place)
            case "root": profile.root = try Self.path(member, at: place)

            case "outside":
                for (index, text) in try member.texts(at: place).enumerated() {
                    guard let path = OpenAPI.Path(text) else { throw .unexpected(.string(text), at: place.appending(String(index))) }
                    profile.outside.append(path)
                }

            case "spelling": profile.spelling = try Spelling(member, at: place)
            case "operations": profile.operations = try OpenAPI.Map(texts: member, at: place)
            case "steps": profile.steps = try OpenAPI.Map(texts: member, at: place)
            case "types": profile.types = try OpenAPI.Map(texts: member, at: place)
            case "prefixes": profile.prefixes = try OpenAPI.Map(texts: member, at: place)
            case "properties": profile.properties = try OpenAPI.Map(texts: member, at: place)
            case "values": profile.values = try Self.values(member, at: place)
            case "records": profile.records = try member.texts(at: place)

            case "description":
                let file = try member.text(at: place)
                do throws(Path.Error) {
                    profile.description = try Path(validating: file)
                } catch {
                    throw .unexpected(.string(file), at: place)
                }

            case "also": profile.also = try member.texts(at: place)

            case "copies":
                for (address, file) in try OpenAPI.Map(texts: member, at: place) {
                    do throws(Path.Error) {
                        profile.copies[address] = try Path(validating: file)
                    } catch {
                        throw .unexpected(.string(file), at: place.appending(address))
                    }
                }

            case "paths": profile.paths = try OpenAPI.Map(texts: member, at: place)

            case "parameters", "headers":
                guard let entries = member.object else { throw .unexpected(member, at: place) }
                for entry in entries where !entry.value.isNull && entry.value.object == nil {
                    throw .unexpected(entry.value, at: place.appending(entry.key))
                }
                if name == "headers" { profile.headers = member } else { profile.parameters = member }

            case "renames":
                for (file, names) in try OpenAPI.Map(members: member, at: place) {
                    profile.renames[file] = try OpenAPI.Map(texts: names, at: place.appending(file))
                }

            case "fileCorrections":
                for (file, correction) in try OpenAPI.Map(members: member, at: place) {
                    guard correction.object != nil else { throw .unexpected(correction, at: place.appending(file)) }
                    profile.fileCorrections[file] = correction
                }

            case "omitted": profile.omitted = try member.texts(at: place)
            case "placeholders": profile.placeholders = try member.texts(at: place)

            case "anonymized":
                guard let isAsked = member.bool else { throw .unexpected(member, at: place) }
                profile.anonymized = isAsked

            case "reserved": profile.reserved = try member.texts(at: place)
            case "addresses": profile.addresses = try member.texts(at: place)

            case "wsdl": profile.wsdl = try Service(member, at: place)

            case "arguments":
                guard let isAsked = member.bool else { throw .unexpected(member, at: place) }
                profile.arguments = isAsked

            case "shared":
                guard let isAsked = member.bool else { throw .unexpected(member, at: place) }
                profile.shared = isAsked

            case "directions":
                guard let isAsked = member.bool else { throw .unexpected(member, at: place) }
                profile.directions = isAsked

            case "files":
                guard let files = member.number.flatMap({ Int("\($0)") }), files > 0 else { throw .unexpected(member, at: place) }
                profile.files = files

            case "typesShare":
                guard let share = member.number.flatMap({ Int("\($0)") }), (1...100).contains(share) else { throw .unexpected(member, at: place) }
                profile.typesShare = share

            case "contractsShare":
                guard let share = member.number.flatMap({ Int("\($0)") }), (1...100).contains(share) else { throw .unexpected(member, at: place) }
                profile.contractsShare = share

            case "corrections":
                guard member.object != nil else { throw .unexpected(member, at: place) }
                profile.corrections = member

            case "accepts": profile.accepts = try member.text(at: place)
            case "integers": profile.integers = try Self.places(member, at: place)
            case "decimals": profile.decimals = try Self.places(member, at: place)

            case "graphql": profile.queries = try Queries(member, at: place)
            case "formats": profile.formats = try Self.formats(member, at: place)
            case "deprecations": profile.deprecations = try Self.formats(member, at: place)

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

    private static func places(
        _ value: IETF.RFC.`8259`.Value,
        at location: JSON_Schema.Location
    ) throws(OpenAPI.Error) -> [JSON_Schema.Location] {
        var places: [JSON_Schema.Location] = []
        for (index, text) in try value.texts(at: location).enumerated() {
            guard let place = JSON_Schema.Location(text) else { throw .unexpected(.string(text), at: location.appending(String(index))) }
            places.append(place)
        }
        return places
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
