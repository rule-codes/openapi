#if Compiled
    import Coder
    public import HTTP
    public import HTTP_Router_Arguments
    public import JSON
    public import Shop

    extension Shop.API.Raw.Head.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("file_id", String.coder)
                ),
                forward: { values throws(JSON.Error) in Self(parameters: ((), values)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in value.parameters.1 }
            )
        }
    }

    extension Shop.API.Raw.Reply.HeadHeaders: JSON.Coded {
        public static var coder: HTTP.Header.Arguments<Self> { .init() }
    }
#endif
