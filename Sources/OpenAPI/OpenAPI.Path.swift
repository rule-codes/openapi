extension OpenAPI {

    public struct Path: Sendable, Hashable {

        public var segments: [Segment]

        public init(_ segments: [Segment]) {
            self.segments = segments
        }
    }
}

extension OpenAPI.Path: LosslessStringConvertible {

    public init?(_ description: String) {
        guard description.hasPrefix("/") else { return nil }
        segments = []
        guard description != "/" else { return }
        for text in description.dropFirst().split(separator: "/", omittingEmptySubsequences: false) {
            guard let segment = Segment(String(text)) else { return nil }
            segments.append(segment)
        }
    }

    public var description: String { "/" + segments.map(\.description).joined(separator: "/") }
}
