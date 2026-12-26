#if Compiled
    import Coder
    import IETF_RFC_9562
    public import JSON
    import JSON_IETF_RFC_9562
    public import Shop

    extension Shop.API.Orders.Notes.Get.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("order_id", String.coder),
                    JSON.Member("note_id", Coder::Coder.Text<IETF.RFC.`9562`.UUID>.coder)
                ),
                forward: { values throws(JSON.Error) in Self(parameters: (((), values.0), values.1)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in (value.parameters.0.1, value.parameters.1) }
            )
        }
    }
#endif
