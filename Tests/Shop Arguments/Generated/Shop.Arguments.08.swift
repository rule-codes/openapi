#if Compiled
    import Coder
    public import JSON
    public import Shop

    extension Shop.API.Chat.Create.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("request", Shop.API.Chat.Request.Create.coder)
                ),
                forward: { values throws(JSON.Error) in Self(parameters: ((), values)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in value.parameters.1 }
            )
        }
    }
#endif
