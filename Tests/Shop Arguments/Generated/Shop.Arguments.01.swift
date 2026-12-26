#if Compiled
    import Coder
    import Form
    import Form_JSON
    import HTTP
    import HTTP_Router_Arguments
    public import JSON
    public import Shop

    extension Shop.API.Counters.Update.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("counter_id", UInt64.coder),
                    JSON.Member("query", Form.JSON(Shop.API.Counters.Request.UpdateQuery.fields), absent: .init()),
                    JSON.Member("headers", HTTP.Header.Arguments(Shop.API.Counters.Request.UpdateHeaders.self), absent: .init()),
                    JSON.Member("request", Shop.API.Counters.Request.Update.coder)
                ),
                forward: { values throws(JSON.Error) in Self(parameters: (((((), values.0), values.1), values.2), values.3)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in (value.parameters.0.0.0.1, value.parameters.0.0.1, value.parameters.0.1, value.parameters.1) }
            )
        }
    }
#endif
