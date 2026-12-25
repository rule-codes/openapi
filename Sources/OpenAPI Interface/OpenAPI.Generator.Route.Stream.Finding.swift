extension OpenAPI.Generator.Route.Stream {

    enum Finding {

        case none

        case untyped(String)

        case refused(OpenAPI.Generator.Refusal.Reason)

        case stream(OpenAPI.Generator.Route.Stream)
    }
}

extension OpenAPI.Generator.Route.Stream.Finding {

    var stream: OpenAPI.Generator.Route.Stream? {
        guard case .stream(let stream) = self else { return nil }
        return stream
    }
}
