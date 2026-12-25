extension OpenAPI.Generator.Record {

    public struct Change: Sendable, Hashable {

        public var entry: String

        public var earlier: String

        public var now: String?
    }
}

extension OpenAPI.Generator.Record.Change: CustomStringConvertible {

    public var description: String {
        let name = entry == earlier ? earlier : "\(entry): \(earlier)"
        return now.map { "\(name) would become \($0)" } ?? "\(name) would vanish"
    }
}
