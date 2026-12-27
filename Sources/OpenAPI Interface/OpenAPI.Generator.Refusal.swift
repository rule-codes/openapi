extension OpenAPI.Generator {

    public struct Refusal: Sendable, Hashable {

        public var kind: Kind

        public var entry: String

        public var reason: Reason

        public var holder: String?
    }
}

extension OpenAPI.Generator.Refusal: CustomStringConvertible {

    public var description: String {
        "\(kind.rawValue) \(entry): \(reason.rawValue)" + (holder.map { ", by \($0)" } ?? "")
    }
}
