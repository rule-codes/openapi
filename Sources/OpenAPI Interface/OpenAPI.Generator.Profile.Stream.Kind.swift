extension OpenAPI.Generator.Profile.Stream {

    public enum Kind: String, Sendable, Hashable {

        case events

        case named

        case lines
    }
}

extension OpenAPI.Generator.Profile.Stream.Kind {

    private static let lined: Set<String> = [
        "application/x-ndjson", "application/ndjson", "application/jsonl", "application/x-jsonl", "application/jsonlines",
        "application/x-jsonlines",
    ]

    init?(media type: String) {
        let essence = OpenAPI.Generator.Raw.essence(type)
        if essence == "text/event-stream" {
            self = .events
        } else if Self.lined.contains(essence) {
            self = .lines
        } else {
            return nil
        }
    }

    var media: String { self == .lines ? "application/x-ndjson" : "text/event-stream" }
}
