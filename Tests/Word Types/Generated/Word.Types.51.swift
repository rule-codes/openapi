#if Compiled
    public import JSON

    extension Word {
        public enum Tag: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            indirect case `self`(Swift.String)
            indirect case `init`(Swift.String)
            indirect case `default`(Swift.String)
            indirect case type(Swift.String)
            indirect case `protocol`(Swift.String)
            indirect case any(Swift.String)
            indirect case string(Swift.String)
            indirect case optional(Swift.String)
            indirect case error(Swift.String)
            indirect case array(Swift.String)
            indirect case bool(Swift.String)
            indirect case int64(Swift.String)
            indirect case set(Swift.String)
            indirect case hashable(Swift.String)
            indirect case coderValue(Swift.String)
            indirect case codec(Swift.String)
            indirect case fields(Swift.String)
            indirect case json(Swift.String)
            indirect case form(Swift.String)
            indirect case swift(Swift.String)
            indirect case body(Swift.String)
            indirect case path(Swift.String)
            indirect case interface(Swift.String)
            indirect case rest(Swift.String)
            indirect case named(Swift.String)
            indirect case coded(Swift.String)
            indirect case nested(Swift.String)
            indirect case indirect(Swift.String)
            indirect case call(Swift.String)
            indirect case model(Swift.String)
            indirect case otherValue(Swift.String)
            indirect case description(Swift.String)
            case other(JSON::JSON)
        }
    }

    extension Word.Tag {
        public static var coder: Word.AlternativesValue<Self> {
            .init(
                read: { (json: JSON::JSON) throws(JSON::JSON.Error) in
                    if Word.has(json, ["self"]) { return .`self`(try Swift.String.coder.parse(json: json["self"])) }
                    if Word.has(json, ["init"]) { return .`init`(try Swift.String.coder.parse(json: json["init"])) }
                    if Word.has(json, ["default"]) { return .`default`(try Swift.String.coder.parse(json: json["default"])) }
                    if Word.has(json, ["type"]) { return .type(try Swift.String.coder.parse(json: json["type"])) }
                    if Word.has(json, ["protocol"]) { return .`protocol`(try Swift.String.coder.parse(json: json["protocol"])) }
                    if Word.has(json, ["any"]) { return .any(try Swift.String.coder.parse(json: json["any"])) }
                    if Word.has(json, ["string"]) { return .string(try Swift.String.coder.parse(json: json["string"])) }
                    if Word.has(json, ["optional"]) { return .optional(try Swift.String.coder.parse(json: json["optional"])) }
                    if Word.has(json, ["error"]) { return .error(try Swift.String.coder.parse(json: json["error"])) }
                    if Word.has(json, ["array"]) { return .array(try Swift.String.coder.parse(json: json["array"])) }
                    if Word.has(json, ["bool"]) { return .bool(try Swift.String.coder.parse(json: json["bool"])) }
                    if Word.has(json, ["int64"]) { return .int64(try Swift.String.coder.parse(json: json["int64"])) }
                    if Word.has(json, ["set"]) { return .set(try Swift.String.coder.parse(json: json["set"])) }
                    if Word.has(json, ["hashable"]) { return .hashable(try Swift.String.coder.parse(json: json["hashable"])) }
                    if Word.has(json, ["coder"]) { return .coderValue(try Swift.String.coder.parse(json: json["coder"])) }
                    if Word.has(json, ["codec"]) { return .codec(try Swift.String.coder.parse(json: json["codec"])) }
                    if Word.has(json, ["fields"]) { return .fields(try Swift.String.coder.parse(json: json["fields"])) }
                    if Word.has(json, ["json"]) { return .json(try Swift.String.coder.parse(json: json["json"])) }
                    if Word.has(json, ["form"]) { return .form(try Swift.String.coder.parse(json: json["form"])) }
                    if Word.has(json, ["swift"]) { return .swift(try Swift.String.coder.parse(json: json["swift"])) }
                    if Word.has(json, ["body"]) { return .body(try Swift.String.coder.parse(json: json["body"])) }
                    if Word.has(json, ["path"]) { return .path(try Swift.String.coder.parse(json: json["path"])) }
                    if Word.has(json, ["interface"]) { return .interface(try Swift.String.coder.parse(json: json["interface"])) }
                    if Word.has(json, ["rest"]) { return .rest(try Swift.String.coder.parse(json: json["rest"])) }
                    if Word.has(json, ["named"]) { return .named(try Swift.String.coder.parse(json: json["named"])) }
                    if Word.has(json, ["coded"]) { return .coded(try Swift.String.coder.parse(json: json["coded"])) }
                    if Word.has(json, ["nested"]) { return .nested(try Swift.String.coder.parse(json: json["nested"])) }
                    if Word.has(json, ["indirect"]) { return .indirect(try Swift.String.coder.parse(json: json["indirect"])) }
                    if Word.has(json, ["call"]) { return .call(try Swift.String.coder.parse(json: json["call"])) }
                    if Word.has(json, ["model"]) { return .model(try Swift.String.coder.parse(json: json["model"])) }
                    if Word.has(json, ["other"]) { return .otherValue(try Swift.String.coder.parse(json: json["other"])) }
                    if Word.has(json, ["description"]) { return .description(try Swift.String.coder.parse(json: json["description"])) }
                    return .other(json)
                },
                write: { (value: Self) throws(JSON::JSON.Error) in
                    switch value {
                    case .`self`(let value): .object([("self", try Swift.String.coder.json(value))])
                    case .`init`(let value): .object([("init", try Swift.String.coder.json(value))])
                    case .`default`(let value): .object([("default", try Swift.String.coder.json(value))])
                    case .type(let value): .object([("type", try Swift.String.coder.json(value))])
                    case .`protocol`(let value): .object([("protocol", try Swift.String.coder.json(value))])
                    case .any(let value): .object([("any", try Swift.String.coder.json(value))])
                    case .string(let value): .object([("string", try Swift.String.coder.json(value))])
                    case .optional(let value): .object([("optional", try Swift.String.coder.json(value))])
                    case .error(let value): .object([("error", try Swift.String.coder.json(value))])
                    case .array(let value): .object([("array", try Swift.String.coder.json(value))])
                    case .bool(let value): .object([("bool", try Swift.String.coder.json(value))])
                    case .int64(let value): .object([("int64", try Swift.String.coder.json(value))])
                    case .set(let value): .object([("set", try Swift.String.coder.json(value))])
                    case .hashable(let value): .object([("hashable", try Swift.String.coder.json(value))])
                    case .coderValue(let value): .object([("coder", try Swift.String.coder.json(value))])
                    case .codec(let value): .object([("codec", try Swift.String.coder.json(value))])
                    case .fields(let value): .object([("fields", try Swift.String.coder.json(value))])
                    case .json(let value): .object([("json", try Swift.String.coder.json(value))])
                    case .form(let value): .object([("form", try Swift.String.coder.json(value))])
                    case .swift(let value): .object([("swift", try Swift.String.coder.json(value))])
                    case .body(let value): .object([("body", try Swift.String.coder.json(value))])
                    case .path(let value): .object([("path", try Swift.String.coder.json(value))])
                    case .interface(let value): .object([("interface", try Swift.String.coder.json(value))])
                    case .rest(let value): .object([("rest", try Swift.String.coder.json(value))])
                    case .named(let value): .object([("named", try Swift.String.coder.json(value))])
                    case .coded(let value): .object([("coded", try Swift.String.coder.json(value))])
                    case .nested(let value): .object([("nested", try Swift.String.coder.json(value))])
                    case .indirect(let value): .object([("indirect", try Swift.String.coder.json(value))])
                    case .call(let value): .object([("call", try Swift.String.coder.json(value))])
                    case .model(let value): .object([("model", try Swift.String.coder.json(value))])
                    case .otherValue(let value): .object([("other", try Swift.String.coder.json(value))])
                    case .description(let value): .object([("description", try Swift.String.coder.json(value))])
                    case .other(let value): value
                    }
                }
            )
        }
    }
#endif
