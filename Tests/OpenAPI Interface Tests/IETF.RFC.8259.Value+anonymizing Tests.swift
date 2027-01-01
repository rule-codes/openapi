import OpenAPI_Interface
import Testing

@Suite struct `IETF.RFC.8259.Value+anonymizing Tests` {}

extension `IETF.RFC.8259.Value+anonymizing Tests` {

    static func value(_ text: String) throws -> IETF.RFC.`8259`.Value {
        try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) })
    }

    @Test
    func `every free string in an example becomes an invented one, and a name that is example stays`() throws {
        let described = try Self.value(
            #"""
            {"properties": {"example": {"enum": ["open"], "type": "string"}},
             "examples": {"a": {"value": {"name": "Jane Doe", "status": "open", "country": "US", "price": "-0.5",
               "created": "2026-12-30T10:00:00Z", "to": "+442071838750", "mail": "jane@company.com",
               "url": "https://company.com/jane", "count": 3}}}}
            """#
        )
        let expected = try Self.value(
            #"""
            {"properties": {"example": {"enum": ["open"], "type": "string"}},
             "examples": {"a": {"value": {"name": "example", "status": "open", "country": "US", "price": "-0.5",
               "created": "2026-12-30T10:00:00Z", "to": "+14155550100", "mail": "user@example.com",
               "url": "https://example.com", "count": 3}}}}
            """#
        )
        let anonymized = IETF.RFC.`8259`.Value(anonymizing: described)
        #expect(anonymized == expected)
        #expect(IETF.RFC.`8259`.Value(anonymizing: anonymized) == anonymized)
    }

    @Test(arguments: [
        ("such as +442071838750.", "such as +14155550100."),
        ("from +1(510) 720-0000 on", "from +14155550100 on"),
        ("call (510) 720-0000 or 510-720-9999", "call (415) 555-0100 or 415-555-0100"),
        ("mail jane.doe@company.com, not user@example.com", "mail user@example.com, not user@example.com"),
        ("SID AC" + String(repeating: "0f", count: 16), "SID AC" + String(repeating: "a", count: 32)),
        ("business 360051670533 on 2026-12-30", "business 360051670533 on 2026-12-30"),
    ])
    func `what may be personal in prose becomes an invented one, once`(text: String, expected: String) {
        let anonymized = IETF.RFC.`8259`.Value(anonymizing: ["description": .string(text)])
        #expect(anonymized == ["description": .string(expected)])
        #expect(IETF.RFC.`8259`.Value(anonymizing: anonymized) == anonymized)
    }
}
