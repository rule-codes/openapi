#if Compiled
    public import JSON
    public import JSON_Macros

    extension Library {
        public enum PersonKey: Hashable, Sendable, JSON.Coded {
            indirect case id(Library.PersonKey.Id)
            indirect case name(Library.PersonKey.Name)
            indirect case card(Library.PersonKey.Card)
            case other(JSON)
        }
    }

    extension Library.PersonKey {
        public static var coder: Library.Alternatives<Self> {
            .init(
                read: { (json: JSON) throws(JSON.Error) in
                    if json.isObject && Library.has(json, ["id"]) { return .id(try Library.PersonKey.Id.coder.parse(json: json)) }
                    if json.isObject && Library.has(json, ["name"]) { return .name(try Library.PersonKey.Name.coder.parse(json: json)) }
                    if json.isObject && Library.has(json, ["card"]) { return .card(try Library.PersonKey.Card.coder.parse(json: json)) }
                    return .other(json)
                },
                write: { (value: Self) throws(JSON.Error) in
                    switch value {
                    case .id(let value): try Library.PersonKey.Id.coder.json(value)
                    case .name(let value): try Library.PersonKey.Name.coder.json(value)
                    case .card(let value): try Library.PersonKey.Card.coder.json(value)
                    case .other(let value): value
                    }
                }
            )
        }
    }

    extension Library.PersonKey {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Id: Hashable, Sendable, JSON.Coded {
            public var id: String

            public init(id: String) {
                self.id = id
            }
        }
    }

    extension Library.PersonKey {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Name: Hashable, Sendable, JSON.Coded {
            public var name: String

            public init(name: String) {
                self.name = name
            }
        }
    }

    extension Library.PersonKey {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Card: Hashable, Sendable, JSON.Coded {
            public var card: Int32

            public init(card: Int32) {
                self.card = card
            }
        }
    }
#endif
