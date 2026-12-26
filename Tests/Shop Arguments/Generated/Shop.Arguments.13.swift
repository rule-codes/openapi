#if Compiled
    import Coder
    import IETF_RFC_9562
    public import JSON
    import JSON_IETF_RFC_9562
    public import Shop

    extension Shop.API.Gates.Update.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("gate_id", Coder::Coder.Text<IETF.RFC.`9562`.UUID>.coder)
                ),
                forward: { values throws(JSON.Error) in Self(parameters: ((), values)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in value.parameters.1 }
            )
        }
    }

    extension Shop.API.Gates.Delete.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("gate_id", Coder::Coder.Text<IETF.RFC.`9562`.UUID>.coder)
                ),
                forward: { values throws(JSON.Error) in Self(parameters: ((), values)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in value.parameters.1 }
            )
        }
    }

    extension Shop.API.Gates.Open.Input: JSON.Coded {
        public static var coder: some JSON.Coding<Self> {
            Map.Coder(
                upstream: JSON.Object(
                    JSON.Member("gate_id", Coder::Coder.Text<IETF.RFC.`9562`.UUID>.coder)
                ),
                forward: { values throws(JSON.Error) in Self(parameters: ((), values)) },
                backward: { (value: borrowing Self) throws(JSON.Error) in value.parameters.1 }
            )
        }
    }
#endif
