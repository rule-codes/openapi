#if Compiled
    import Coder
    import HTTP
    import HTTP_Router_Arguments
    public import JSON
    public import Shop

    extension Shop.API.Receipts.Create.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("headers", HTTP.Header.Arguments(Shop.API.Receipts.Request.CreateHeaders.self)),
                    JSON.Member("request", Shop.API.Receipts.Request.Create.coder)
                ),
                forward: { values throws(JSON.Error) in Self(parameters: (((), values.0), values.1)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in (value.parameters.0.1, value.parameters.1) }
            )
        }
    }
#endif
