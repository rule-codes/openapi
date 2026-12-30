#if Compiled
    import Coder
    public import JSON
    public import Shop

    extension Shop.API.Members.Get.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("member_id", String.coder)
                ),
                forward: { values throws(JSON.Error) in Self(parameters: ((), values)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in value.parameters.1 }
            )
        }
    }

    extension Shop.API.Members.Update.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("member_id", String.coder),
                    JSON.Member("request", Shop.API.Members.Request.Update.coder)
                ),
                forward: { values throws(JSON.Error) in Self(parameters: (((), values.0), values.1)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in (value.parameters.0.1, value.parameters.1) }
            )
        }
    }
#endif
