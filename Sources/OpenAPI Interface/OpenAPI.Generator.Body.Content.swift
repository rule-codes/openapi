extension OpenAPI.Generator.Body {

    enum Content: Equatable {

        case json

        case form

        case multipart

        case lines

        case table

        case other(String)
    }
}

extension OpenAPI.Generator.Body.Content {

    init?(_ type: String) {
        let essence = OpenAPI.Generator.Raw.essence(type)
        guard essence.contains("/"), !essence.contains("*") else { return nil }
        self =
            if ["ndjson", "jsonl", "json-lines", "jsonlines", "json-seq"].contains(where: essence.contains) {
                .lines
            } else if essence.contains("json") {
                .json
            } else if essence.contains("urlencoded") {
                .form
            } else if essence.hasSuffix("form-data") {
                .multipart
            } else if essence.hasSuffix("/csv") {
                .table
            } else {
                .other(essence)
            }
    }

    var isStructured: Bool {
        switch self {
        case .json, .form, .multipart: true
        case .lines, .table, .other: false
        }
    }

    var isFormat: Bool {
        switch self {
        case .lines, .table: true
        case .json, .form, .multipart, .other: false
        }
    }

    var word: String {
        switch self {
        case .json: "JSON"
        case .form: "Form"
        case .multipart: "Multipart"
        case .lines: "NDJSON"
        case .table: "CSV"

        case .other(let essence):
            switch essence {
            case "application/sdp": "SDP"
            case "application/octet-stream": "Bytes"
            case "text/plain": "Text"
            case "application/xml", "text/xml": "XML"
            default: OpenAPI.Generator.Name(Self.subtype(essence)).type
            }
        }
    }

    static func version(_ essence: String) -> String {
        var name = subtype(essence)[...]
        if name.hasSuffix("+json") { name = name.dropLast("+json".count) }
        return OpenAPI.Generator.Name(String(name)).type
    }

    private static func subtype(_ essence: String) -> String {
        var name = essence.drop { $0 != "/" }.dropFirst()
        for prefix in ["x-", "vnd."] where name.hasPrefix(prefix) { name = name.dropFirst(prefix.count) }
        return String(name)
    }
}
