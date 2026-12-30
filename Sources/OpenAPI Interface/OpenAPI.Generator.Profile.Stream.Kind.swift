extension OpenAPI.Generator.Profile.Stream {

    public enum Kind: String, Sendable, Hashable {

        case events

        case named

        case text

        case lines

        case messages

        case bytes
    }
}

extension OpenAPI.Generator.Profile.Stream.Kind {

    private static let lined: Set<String> = [
        "application/x-ndjson", "application/ndjson", "application/jsonl", "application/x-jsonl", "application/jsonlines",
        "application/x-jsonlines", "application/stream+json",
    ]

    init?(media type: String) {
        let essence = OpenAPI.Generator.Raw.essence(type)
        if essence == "text/event-stream" {
            self = .events
        } else if Self.lined.contains(essence) || essence == "application/json" && Self.isWatch(type) {
            self = .lines
        } else if essence == Self.eventStream {
            self = .messages
        } else {
            return nil
        }
    }

    private static func isWatch(_ type: String) -> Bool {
        type.split(separator: ";").dropFirst().contains { $0.filter { !$0.isWhitespace }.lowercased() == "stream=watch" }
    }

    private static let eventStream = "application/vnd.amazon.eventstream"

    var media: String {
        switch self {
        case .events, .named, .text: "text/event-stream"
        case .lines: "application/x-ndjson"
        case .messages: Self.eventStream
        case .bytes: "application/octet-stream"
        }
    }
}
