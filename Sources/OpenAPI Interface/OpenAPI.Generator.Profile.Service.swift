public import Path
import Product_Macro

extension OpenAPI.Generator.Profile {

    @Memberwise
    public struct Service: Sendable, Hashable {

        public var file: Path

        public var name: String?

        public var port: String?

        public var formats: OpenAPI.Map<String> = [:]

        public var parameters: [IETF.RFC.`8259`.Value] = []

        public var omitted: [String] = []
    }
}

extension OpenAPI.Generator.Profile.Service {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        var file: Path?
        var service = Self(file: "-")
        for (name, member) in try OpenAPI.Map(members: value, at: location) {
            let place = location.appending(name)
            switch name {
            case "file":
                let text = try member.text(at: place)
                do throws(Path.Error) {
                    file = try Path(validating: text)
                } catch {
                    throw .unexpected(member, at: place)
                }

            case "service": service.name = try member.text(at: place)
            case "port": service.port = try member.text(at: place)
            case "formats": service.formats = try OpenAPI.Map(texts: member, at: place)

            case "parameters":
                guard let parameters = member.array else { throw .unexpected(member, at: place) }
                service.parameters = Swift.Array(parameters)

            case "omitted": service.omitted = try member.texts(at: place)
            default: throw .unexpected(member, at: place)
            }
        }
        guard let file else { throw .missing("file", at: location) }
        service.file = file
        self = service
    }
}
