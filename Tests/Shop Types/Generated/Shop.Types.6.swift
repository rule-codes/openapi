#if Compiled
    public import JSON

    extension Shop {
        public enum Event: Hashable, Sendable, JSON.Coded {
            indirect case order(Shop.Order)
            indirect case buyer(Shop.Buyer)
            indirect case attachment(Shop.Attachment)
            case other(JSON)
        }
    }

    extension Shop.Event {
        public static var coder: Shop.Alternatives<Self> {
            .init(
                read: { (json: JSON) throws(JSON.Error) in
                    if json.isObject && json["object"] == .string("order") { return .order(try Shop.Order.coder.parse(json: json)) }
                    if json.isObject && json["object"] == .string("buyer") { return .buyer(try Shop.Buyer.coder.parse(json: json)) }
                    if json.isObject && Shop.has(json, ["name", "content"]) { return .attachment(try Shop.Attachment.coder.parse(json: json)) }
                    return .other(json)
                },
                write: { (value: Self) throws(JSON.Error) in
                    switch value {
                    case .order(let value): try Shop.Order.coder.json(value)
                    case .buyer(let value): try Shop.Buyer.coder.json(value)
                    case .attachment(let value): try Shop.Attachment.coder.json(value)
                    case .other(let value): value
                    }
                }
            )
        }
    }
#endif
