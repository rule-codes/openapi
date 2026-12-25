extension OpenAPI.Generator {

    enum Encoding: Hashable {

        case json

        case form(Arrays)

        case reply

        case query

        case xml
    }
}

extension OpenAPI.Generator.Encoding {

    init(_ styles: some Swift::Sequence<OpenAPI.Style?>) {
        self = .form(styles.contains(.deepObject) ? .indexed : .repeated)
    }

    var isForm: Bool { self != .json && self != .xml }

    var isWritten: Bool { self == .xml || self == .query }

    var suffix: String {
        switch self {
        case .json: "JSON"
        case .xml: "XML"
        case .form(.repeated): "Form"
        case .form(.indexed): "IndexedForm"
        case .reply: "ReplyForm"
        case .query: "DottedForm"
        }
    }

    var box: String { self == .json ? "Indirect" : self == .xml ? "Nested" : "Looped" }

    var keepsOther: Bool { !isForm || self == .reply }

    var conformances: String { "Hashable, Sendable, " + (self == .xml ? "XML.Coded" : isForm ? "Form.Coded" : "JSON.Coded") }

    var attribute: String? {
        switch self {
        case .xml, .query: nil
        case .json: "@Coded(keys: .snake, nulls: .omitted)"
        case .form(.indexed): "@Form(keys: .snake)"
        case .form(.repeated), .reply: "@Form(keys: .snake, arrays: .repeated)"
        }
    }

    func coder(_ type: String) -> String {
        if self == .xml { return "\(type).markup" }
        let space = isForm ? "Form" : "JSON"
        if type.hasSuffix("?") { return "\(space).Optional(\(coder(String(type.dropLast()))))" }
        if type.hasPrefix("[String: ") { return "\(space).Dictionary(\(coder(String(type.dropFirst(9).dropLast()))))" }
        if type.hasPrefix("[") {
            let array = self == .form(.repeated) || self == .reply ? "Repeated" : "Array"
            return "\(space).\(array)(\(coder(String(type.dropFirst().dropLast()))))"
        }
        return type + (isForm ? ".fields" : ".coder")
    }
}
