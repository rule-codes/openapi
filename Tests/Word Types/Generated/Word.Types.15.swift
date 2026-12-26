#if Compiled
    public import Coder
    public import IETF_RFC_9562
    public import JSON
    import JSON_IETF_RFC_9562

    extension Word {
        public enum PointId: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            indirect case integer(UInt64)
            indirect case text(Coder::Coder.Text<IETF::IETF.RFC.`9562`.UUID>)
            case other(JSON::JSON)
        }
    }

    extension Word.PointId {
        public static var coder: Word.AlternativesValue<Self> {
            .init(
                read: { (json: JSON::JSON) throws(JSON::JSON.Error) in
                    if json.isNumber { return .integer(try UInt64.coder.parse(json: json)) }
                    if json.isString { return .text(try Coder::Coder.Text<IETF::IETF.RFC.`9562`.UUID>.coder.parse(json: json)) }
                    return .other(json)
                },
                write: { (value: Self) throws(JSON::JSON.Error) in
                    switch value {
                    case .integer(let value): try UInt64.coder.json(value)
                    case .text(let value): try Coder::Coder.Text<IETF::IETF.RFC.`9562`.UUID>.coder.json(value)
                    case .other(let value): value
                    }
                }
            )
        }
    }
#endif
