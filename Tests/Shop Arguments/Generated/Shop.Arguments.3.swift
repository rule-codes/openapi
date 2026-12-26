#if Compiled
    import Coder
    import Form
    import Form_JSON
    public import JSON
    public import Shop

    extension Shop.API.Orders.Progress.Get.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("order_id", String.coder),
                    JSON.Member("query", Form.JSON(Shop.API.Orders.Progress.Request.GetQuery.fields), absent: .init())
                ),
                forward: { values throws(JSON.Error) in Self(parameters: (((), values.0), values.1)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in (value.parameters.0.1, value.parameters.1) }
            )
        }
    }
#endif
