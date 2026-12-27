#if Compiled
    public import Coder
    public import GraphQL_Interface
    public import IETF_RFC_3339
    import JSON_IETF_RFC_3339

    extension Library {
        public enum Loan {}
    }

    extension GraphQL.Fields<Library.Loan> {
        public func book<Value>(@GraphQL.Builder<Library.Book> _ choose: (GraphQL.Fields<Library.Book>) -> GraphQL.Choice<Library.Book, Value>) -> GraphQL.Choice<Library.Loan, Value> {
            .init("book", choosing: choose(.init())) { $0 }
        }

        public var until: GraphQL.Choice<Library.Loan, Coder::Coder.Text<IETF.RFC.`3339`.DateTime>?> { .init("until") }
    }
#endif
