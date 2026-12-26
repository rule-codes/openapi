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

    var own: Coded? {
        guard !result.isEmpty else { return nil }
        let output = String(result.dropFirst(" -> ".count))
        let type = output.hasSuffix("?") ? "Swift.Optional<\(output.dropLast())>" : output
        return Coded(output: output, type: "\(type).Reply", value: "\(type).reply", isJSON: true)
    }
}
