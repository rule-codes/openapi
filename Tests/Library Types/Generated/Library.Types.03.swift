#if Compiled
    public import Coder
    public import GraphQL_Interface
    public import IETF_RFC_3339
    public import JSON
    import JSON_IETF_RFC_3339

    extension Library {
        public enum Desk {}
    }

    extension GraphQL.Fields<Library.Desk> {
        public func lend<Value>(
            book: String,
            to: Library.PersonInput,
            until: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>? = nil,
            note: JSON? = nil,
            @GraphQL.Builder<Library.Loan> _ choose: (GraphQL.Fields<Library.Loan>) -> GraphQL.Choice<Library.Loan, Value>
        ) -> GraphQL.Choice<Library.Desk, Value> {
            .init(
                "lend",
                [.init("book", .required(.named("ID")), book), .init("to", .required(.named("PersonInput")), to), .init("until", .named("Moment"), until), .init("note", .named("Anything"), note)],
                choosing: choose(.init())
            ) {
                $0
            }
        }

        public func find<Value>(
            by: Library.PersonKey,
            @GraphQL.Builder<Library.Person> _ choose: (GraphQL.Fields<Library.Person>) -> GraphQL.Choice<Library.Person, Value>
        ) -> GraphQL.Choice<Library.Desk, Value?> {
            .init("find", [.init("by", .required(.named("PersonKey")), by)], choosing: choose(.init())) { $0.optional }
        }
    }
#endif
