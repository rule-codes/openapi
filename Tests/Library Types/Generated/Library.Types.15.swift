#if Compiled
    public import Coder
    public import Decimal
    public import JSON
    import JSON_Decimal
    public import JSON_Macros

    extension Library {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Price: Hashable, Sendable, JSON.Coded {
            public var amount: Coder::Coder.Text<Decimal::Decimal.Format128>
            public var currency: String

            public init(amount: Coder::Coder.Text<Decimal::Decimal.Format128>, currency: String) {
                self.amount = amount
                self.currency = currency
            }
        }
    }
#endif
