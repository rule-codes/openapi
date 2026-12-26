#if Compiled
    import Coder
    import Form
    import Form_JSON
    public import JSON
    public import Shop

    extension Shop.API.Status.Get.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("query", Form.JSON(Shop.API.Status.Request.GetQuery.fields), absent: .init())
                ),
                forward: { values throws(JSON.Error) in Self(parameters: ((), values)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in value.parameters.1 }
            )
        }
    }
#endif
