#if Compiled
    public import JSON

    extension Shop {
        public enum Tail: Hashable, Sendable, JSON.Coded {
            indirect case line(Shop.Answer)
            case other(JSON)
        }
    }

    extension Shop.Tail {
        public static var coder: Shop.Alternatives<Self> {
            .init(
                read: { (json: JSON) throws(JSON.Error) in
                    if Shop.has(json, ["line"]) { return .line(try Shop.Answer.coder.parse(json: json["line"])) }
                    return .other(json)
                },
                write: { (value: Self) throws(JSON.Error) in
                    switch value {
                    case .line(let value): .object([("line", try Shop.Answer.coder.json(value))])
                    case .other(let value): value
                    }
                }
            )
        }
    }
#endif
