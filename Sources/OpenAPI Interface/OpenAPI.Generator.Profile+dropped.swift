extension OpenAPI.Generator.Profile {
    func dropped(from segments: [OpenAPI.Path.Segment]) -> Int? {
        if segments.starts(with: root.segments) { return root.segments.count }
        return outside.contains { segments.starts(with: $0.segments) } ? 0 : nil
    }
}
