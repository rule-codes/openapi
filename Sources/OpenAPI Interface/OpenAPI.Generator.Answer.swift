extension OpenAPI.Generator {

    struct Answer {

        let result: String

        let body: String?

        let coder: Coded?
    }
}

extension OpenAPI.Generator.Answer {

    static func stream(_ part: String, or failure: String, after headers: Coded?) -> Self {
        let stream = "HTTP.Stream<\(part), \(failure)>"
        guard let headers else { return Self(result: " -> \(stream)", body: nil, coder: nil) }
        return Self(result: " -> HTTP.Reply.Message<\(headers.output), \(stream)>", body: " -> \(stream)", coder: headers)
    }
}
