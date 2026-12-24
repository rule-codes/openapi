import OpenAPI
import Testing

struct Fixture: CustomTestStringConvertible, Sendable {
    let testDescription: String
    let text: String
}

extension Fixture {
    func value() throws -> IETF.RFC.`8259`.Value {
        try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) })
    }

    static func text(_ value: IETF.RFC.`8259`.Value) throws -> String {
        String(describing: value)
    }
}
