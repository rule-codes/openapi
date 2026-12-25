extension OpenAPI.Generator {

    struct Answer {

        let result: String

        let body: String?

        let coder: Coded?
    }
}

extension OpenAPI.Generator.Answer {

    static func stream(_ part: String, or failure: String) -> Self {
        Self(result: " -> HTTP.Stream<\(part), \(failure)>", body: nil, coder: nil)
    }
}
