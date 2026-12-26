#if Compiled
    public import JSON

    extension Word {
        public enum Choice: Swift.Hashable, Swift.Sendable, JSON::JSON.Coded {
            indirect case `self`(Word.SelfValue)
            indirect case type(Word.TypeValue)
            indirect case `protocol`(Word.ProtocolValue)
            indirect case any(Word.`Any`)
            indirect case string(Word.String)
            indirect case optional(Word.Optional)
            indirect case error(Word.Error)
            indirect case array(Word.Array)
            indirect case bool(Word.Bool)
            indirect case double(Word.Double)
            indirect case int64(Word.Int64)
            indirect case set(Word.Set)
            indirect case hashable(Word.Hashable)
            indirect case sendable(Word.Sendable)
            indirect case never(Word.Never)
            indirect case http(Word.HTTP)
            indirect case byte(Word.Byte)
            indirect case xml(Word.XML)
            indirect case json(Word.JSON)
            indirect case form(Word.Form)
            indirect case swift(Word.SwiftValue)
            indirect case coderValue(Word.Coder)
            indirect case codec(Word.Codec)
            indirect case fields(Word.Fields)
            indirect case body(Word.Body)
            indirect case api(Word.APIValue)
            indirect case path(Word.PathValue)
            indirect case interface(Word.Interface)
            indirect case rest(Word.Rest)
            indirect case named(Word.Named)
            indirect case coded(Word.Coded)
            indirect case absent(Word.Absent)
            indirect case failure(Word.FailureValue)
            indirect case change(Word.Change)
            indirect case joined(Word.Joined)
            indirect case expandable(Word.Expandable)
            indirect case alternatives(Word.Alternatives)
            indirect case indirect(Word.Indirect)
            indirect case nested(Word.Nested)
            indirect case looped(Word.Looped)
            indirect case choices(Word.Choices)
            indirect case ietf(Word.IETF)
            indirect case word(Word.WordValue)
            indirect case integer(Swift.Int64)
            case other(JSON::JSON)
        }
    }

    extension Word.Choice {
        public static var coder: Word.AlternativesValue<Self> {
            .init(
                read: { (json: JSON::JSON) throws(JSON::JSON.Error) in
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .`self`(try Word.SelfValue.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .type(try Word.TypeValue.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .`protocol`(try Word.ProtocolValue.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .any(try Word.`Any`.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .string(try Word.String.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .optional(try Word.Optional.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .error(try Word.Error.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .array(try Word.Array.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .bool(try Word.Bool.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .double(try Word.Double.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .int64(try Word.Int64.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .set(try Word.Set.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .hashable(try Word.Hashable.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .sendable(try Word.Sendable.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .never(try Word.Never.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .http(try Word.HTTP.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .byte(try Word.Byte.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .xml(try Word.XML.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .json(try Word.JSON.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .form(try Word.Form.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .swift(try Word.SwiftValue.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .coderValue(try Word.Coder.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .codec(try Word.Codec.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .fields(try Word.Fields.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .body(try Word.Body.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .api(try Word.APIValue.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .path(try Word.PathValue.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .interface(try Word.Interface.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .rest(try Word.Rest.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .named(try Word.Named.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .coded(try Word.Coded.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .absent(try Word.Absent.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .failure(try Word.FailureValue.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .change(try Word.Change.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .joined(try Word.Joined.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .expandable(try Word.Expandable.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .alternatives(try Word.Alternatives.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .indirect(try Word.Indirect.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .nested(try Word.Nested.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .looped(try Word.Looped.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .choices(try Word.Choices.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) {
                        do throws(JSON::JSON.Error) {
                            return .ietf(try Word.IETF.coder.parse(json: json))
                        } catch {}
                    }
                    if json.isObject && Word.has(json, ["name"]) { return .word(try Word.WordValue.coder.parse(json: json)) }
                    if json.isNumber { return .integer(try Swift.Int64.coder.parse(json: json)) }
                    return .other(json)
                },
                write: { (value: Self) throws(JSON::JSON.Error) in
                    switch value {
                    case .`self`(let value): try Word.SelfValue.coder.json(value)
                    case .type(let value): try Word.TypeValue.coder.json(value)
                    case .`protocol`(let value): try Word.ProtocolValue.coder.json(value)
                    case .any(let value): try Word.`Any`.coder.json(value)
                    case .string(let value): try Word.String.coder.json(value)
                    case .optional(let value): try Word.Optional.coder.json(value)
                    case .error(let value): try Word.Error.coder.json(value)
                    case .array(let value): try Word.Array.coder.json(value)
                    case .bool(let value): try Word.Bool.coder.json(value)
                    case .double(let value): try Word.Double.coder.json(value)
                    case .int64(let value): try Word.Int64.coder.json(value)
                    case .set(let value): try Word.Set.coder.json(value)
                    case .hashable(let value): try Word.Hashable.coder.json(value)
                    case .sendable(let value): try Word.Sendable.coder.json(value)
                    case .never(let value): try Word.Never.coder.json(value)
                    case .http(let value): try Word.HTTP.coder.json(value)
                    case .byte(let value): try Word.Byte.coder.json(value)
                    case .xml(let value): try Word.XML.coder.json(value)
                    case .json(let value): try Word.JSON.coder.json(value)
                    case .form(let value): try Word.Form.coder.json(value)
                    case .swift(let value): try Word.SwiftValue.coder.json(value)
                    case .coderValue(let value): try Word.Coder.coder.json(value)
                    case .codec(let value): try Word.Codec.coder.json(value)
                    case .fields(let value): try Word.Fields.coder.json(value)
                    case .body(let value): try Word.Body.coder.json(value)
                    case .api(let value): try Word.APIValue.coder.json(value)
                    case .path(let value): try Word.PathValue.coder.json(value)
                    case .interface(let value): try Word.Interface.coder.json(value)
                    case .rest(let value): try Word.Rest.coder.json(value)
                    case .named(let value): try Word.Named.coder.json(value)
                    case .coded(let value): try Word.Coded.coder.json(value)
                    case .absent(let value): try Word.Absent.coder.json(value)
                    case .failure(let value): try Word.FailureValue.coder.json(value)
                    case .change(let value): try Word.Change.coder.json(value)
                    case .joined(let value): try Word.Joined.coder.json(value)
                    case .expandable(let value): try Word.Expandable.coder.json(value)
                    case .alternatives(let value): try Word.Alternatives.coder.json(value)
                    case .indirect(let value): try Word.Indirect.coder.json(value)
                    case .nested(let value): try Word.Nested.coder.json(value)
                    case .looped(let value): try Word.Looped.coder.json(value)
                    case .choices(let value): try Word.Choices.coder.json(value)
                    case .ietf(let value): try Word.IETF.coder.json(value)
                    case .word(let value): try Word.WordValue.coder.json(value)
                    case .integer(let value): try Swift.Int64.coder.json(value)
                    case .other(let value): value
                    }
                }
            )
        }
    }
#endif
