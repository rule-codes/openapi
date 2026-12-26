#if Compiled
    import Coder
    import Form
    import Form_JSON
    public import HTTP
    public import HTTP_Router_Arguments
    public import JSON
    public import Shop

    extension Shop.API.Orders.List.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("query", Form.JSON(Shop.API.Orders.Request.ListQuery.fields), absent: .init())
                ),
                forward: { values throws(JSON.Error) in Self(parameters: ((), values)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in value.parameters.1 }
            )
        }
    }

    extension Shop.API.Orders.Create.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("headers", HTTP.Header.Arguments(Shop.API.Orders.Request.CreateHeaders.self)),
                    JSON.Member("request", Shop.API.Orders.Request.Create.coder)
                ),
                forward: { values throws(JSON.Error) in Self(parameters: (((), values.0), values.1)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in (value.parameters.0.1, value.parameters.1) }
            )
        }
    }

    extension Shop.API.Orders.Query.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("request", String.coder)
                ),
                forward: { values throws(JSON.Error) in Self(parameters: ((), values)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in value.parameters.1 }
            )
        }
    }

    extension Shop.API.Orders.Update.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("order_id", String.coder),
                    JSON.Member("request", Form.JSON(Shop.API.Orders.Request.Update.fields), absent: .init())
                ),
                forward: { values throws(JSON.Error) in Self(parameters: (((), values.0), values.1)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in (value.parameters.0.1, value.parameters.1) }
            )
        }
    }

    extension Shop.API.Orders.Reply.CreateHeaders: JSON.Coded {
        public static var coder: HTTP.Header.Arguments<Self> { .init() }
    }

    extension Shop.API.Orders.Reply.CreateReply: JSON.Coded {
        public static var coder: HTTP.Reply.Named<Self> {
            .init(
                reading: { (name: String, json: JSON) throws(JSON.Error) in
                    switch name {
                    case "ok": .ok(try Shop.Order.coder.parse(json: json))
                    case "accepted": .accepted(try Shop.Buyer.coder.parse(json: json))
                    case "noContent": .noContent
                    default: nil
                    }
                },
                writing: { (value: Self) throws(JSON.Error) in
                    switch value {
                    case .ok(let value): ("ok", try Shop.Order.coder.json(value))
                    case .accepted(let value): ("accepted", try Shop.Buyer.coder.json(value))
                    case .noContent: ("noContent", .null)
                    }
                }
            )
        }
    }
#endif
