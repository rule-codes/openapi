#if Compiled
    import Coder
    import Form
    import Form_JSON
    public import HTTP
    public import HTTP_Router_Arguments
    import IETF_RFC_9562
    public import JSON
    import JSON_IETF_RFC_9562
    public import Shop

    extension Shop.API.Samples.Update.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("sample_id", Coder::Coder.Text<IETF.RFC.`9562`.UUID>.coder),
                    JSON.Member("query", Form.JSON(Shop.API.Samples.Request.UpdateQuery.fields), absent: .init()),
                    JSON.Member("headers", HTTP.Header.Arguments(Shop.API.Samples.Request.UpdateHeaders.self), absent: .init()),
                    JSON.Member("request", Shop.API.Samples.Request.Update.coder, absent: .init())
                ),
                forward: { values throws(JSON.Error) in Self(parameters: (((((), values.0), values.1), values.2), values.3)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in (value.parameters.0.0.0.1, value.parameters.0.0.1, value.parameters.0.1, value.parameters.1) }
            )
        }
    }

    extension Shop.API.Samples.Reply.UpdateHeaders: JSON.Coded {
        public static var coder: HTTP.Header.Arguments<Self> { .init() }
    }
#endif
