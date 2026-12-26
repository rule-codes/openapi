extension OpenAPI.Generator.Answer {

    struct Coded {

        let output: String

        let type: String

        let value: String

        let isJSON: Bool
    }
}

extension OpenAPI.Generator.Answer.Coded {

    static let nothing = Self(output: "HTTP.Reply.Nothing", type: "HTTP.Reply.Nothing", value: "HTTP.Reply.Nothing()", isJSON: true)

    static func json(_ type: String) -> Self {
        Self(output: type, type: "HTTP.Reply.JSON<\(type).Codec>", value: "HTTP.Reply.JSON(\(type).coder)", isJSON: true)
    }

    static func nullable(_ type: String) -> Self {
        let coded = "Swift.Optional<\(type)>"
        return Self(output: "\(type)?", type: "HTTP.Reply.JSON<\(coded).Codec>", value: "HTTP.Reply.JSON(\(coded).coder)", isJSON: true)
    }

    static func markup(_ type: String, _ coder: String, as tag: String, within outer: String?) -> Self {
        let place = "as: \(tag)" + (outer.map { ", within: \($0)" } ?? "")
        return Self(output: type, type: "HTTP.Reply.XML<\(type)>", value: "HTTP.Reply.XML(\(coder), \(place))", isJSON: false)
    }

    static func raw(_ raw: OpenAPI.Generator.Raw) -> Self { Self(output: raw.type, type: raw.reply, value: raw.answer, isJSON: raw == .text) }

    static func headers(_ type: String) -> Self {
        Self(output: type, type: "HTTP.Header.Form<HTTP.Router.Response, \(type)>", value: "HTTP.Header.reply(\(type).self)", isJSON: true)
    }

    func isCoded(outside namespace: String) -> Bool {
        type.contains("HTTP.Reply.JSON<") && !output.hasPrefix("\(namespace).")
    }

    var optional: Self { Self(output: "\(output)?", type: "HTTP.Reply.Optional<\(type)>", value: "HTTP.Reply.Optional(\(value))", isJSON: isJSON) }

    var followed: Self { Self(output: "\(output)?", type: "HTTP.Reply.Followed<\(type)>", value: "HTTP.Reply.Followed(\(value))", isJSON: isJSON) }

    static func parts(_ headers: Self, _ body: Self, redirects: Bool) -> Self {
        Self(
            output: "HTTP.Reply.Message<\(headers.output), \(body.output)>",
            type: "HTTP.Reply.Parts<\(headers.type), \(body.type)>",
            value: "HTTP.Reply.Parts(\(headers.value), \(body.value)\(redirects ? ", redirects: true" : ""))",
            isJSON: headers.isJSON && body.isJSON
        )
    }

    static func cases(_ type: String, isJSON: Bool) -> Self {
        Self(output: type, type: "HTTP.Reply.Cases<\(type)>", value: "\(type).coder", isJSON: isJSON)
    }

    static func coder(_ type: String, _ cases: [(status: OpenAPI.Generator.Route.Status, body: Self?)]) -> String {
        let known = cases.map(\.status.code).filter { $0 != OpenAPI.Generator.Route.Status.any }
        var read = ""
        var write = ""
        for (status, body) in cases {
            let isAny = status.code == OpenAPI.Generator.Route.Status.any
            let given = body.map { ".\(status.name)(try \($0.value).parse(&reply))" } ?? ".\(status.name)"
            read += "                \(isAny ? "default" : "case \(status.code)"): \(given)\n"
            let code = isAny ? "let code) where ![\(known.joined(separator: ", "))].contains(code)" : "\(status.code))"
            write += "                case (.\(status.name)\(body == nil ? "" : "(let value)"), \(code): "
            write += (body.map { "try \($0.value).serialize(value, into: &reply)" } ?? "break") + "\n"
        }
        if known.count == cases.count { read += "                default: throw .malformed\n" }
        let reply = "reply: inout HTTP.Router.Response) throws(HTTP.Router.Error) in"
        return """
                static var coder: HTTP.Reply.Cases<\(type)> {
                    .init(
                        reading: { (status: HTTP.Status, \(reply)
                            switch status.code {
            \(read)                }
                        },
                        writing: { (value: \(type), status: HTTP.Status, \(reply)
                            switch (value, status.code) {
            \(write)                default: throw .unprintable
                            }
                        }
                    )
                }

            """
    }
}
