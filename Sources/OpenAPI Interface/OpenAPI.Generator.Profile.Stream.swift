import Product_Macro

extension OpenAPI.Generator.Profile {

    @Memberwise
    public struct Stream: Sendable, Hashable {

        public var kind: Kind?

        public var part: String?

        public var end: End?

        public var mark: Mark?

        public var isOmitted: Bool = false
    }
}

extension OpenAPI.Generator.Profile.Stream {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        self.init()
        if value.bool == false {
            isOmitted = true
            return
        }
        for (name, member) in try OpenAPI.Map(members: value, at: location) {
            let place = location.appending(name)
            switch name {
            case "kind":
                guard let kind = Kind(rawValue: try member.text(at: place)) else { throw .unexpected(member, at: place) }
                self.kind = kind

            case "part": part = try member.text(at: place)
            case "end": end = try End(member, at: place)
            case "switch": mark = try Mark(member, at: place)
            default: throw .unexpected(member, at: place)
            }
        }
    }
}
