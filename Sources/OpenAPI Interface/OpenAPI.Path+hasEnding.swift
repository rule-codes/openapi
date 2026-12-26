extension OpenAPI.Path {

    var hasEnding: Bool {
        segments.contains { segment in
            guard case .parameter? = segment.parts.first else { return false }
            return segment.parts.count > 1
        }
    }
}
