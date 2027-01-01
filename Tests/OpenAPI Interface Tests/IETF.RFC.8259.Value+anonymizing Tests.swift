import OpenAPI_Interface
import Testing

@Suite struct `IETF.RFC.8259.Value+anonymizing Tests` {}

extension `IETF.RFC.8259.Value+anonymizing Tests` {

    static func value(_ text: String) throws -> IETF.RFC.`8259`.Value {
        try IETF.RFC.`8259`.Decode.parse(text.utf8.map { Byte($0) })
    }

    @Test
    func `every example goes, and a name that is example stays`() throws {
        let described = try Self.value(
            #"""
            {"components": {"examples": {"a": {"value": "x"}}, "schemas": {"example": {"type": "object",
              "properties": {"examples": {"type": "string", "example": "Jane"}}, "examples": ["Jane"]}}}}
            """#
        )
        let expected = try Self.value(
            #"{"components": {"schemas": {"example": {"type": "object", "properties": {"examples": {"type": "string"}}}}}}"#
        )
        #expect(IETF.RFC.`8259`.Value(anonymizing: described) == expected)
    }

    @Test(arguments: [
        ("such as +442071838750.", "such as +14155550100."),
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
