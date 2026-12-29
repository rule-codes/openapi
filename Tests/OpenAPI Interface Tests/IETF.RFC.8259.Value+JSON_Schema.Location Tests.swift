import Testing

@testable import OpenAPI_Interface

@Suite struct `IETF.RFC.8259.Value+JSON_Schema.Location Tests` {}

extension `IETF.RFC.8259.Value+JSON_Schema.Location Tests` {

    typealias Value = IETF.RFC.`8259`.Value

    static let value: Value = ["a": [1, ["b": 2]], "c": 3]

    @Test
    func `a value is read and set at its place, in objects and in lists`() {
        #expect(Self.value.value(at: ["a", "1", "b"]) == 2)
        #expect(Self.value.setting(4, at: ["a", "1", "b"]) == ["a": [1, ["b": 4]], "c": 3])
        #expect(Self.value.setting(4, at: ["a", "0"]) == ["a": [4, ["b": 2]], "c": 3])
        #expect(Self.value.setting(4, at: []) == 4)
    }

    @Test(arguments: [["d"], ["a", "2"], ["a", "-1"], ["a", "01"], ["c", "x"]])
    func `a place that is not there holds nothing, and setting it changes nothing`(tokens: [String]) {
        #expect(Self.value.value(at: tokens.dropFirst(0)) == nil)
        #expect(Self.value.setting(4, at: tokens.dropFirst(0)) == Self.value)
    }

    @Test
    func `two values differ at their deepest places, and as a whole where their shape differs`() {
        let differences = { (other: Value) in Self.value.differences(from: other, at: JSON_Schema.Location()).map(\.description) }

        #expect(differences(Self.value).isEmpty)
        #expect(differences(["a": [0, ["b": 5]], "c": 3]) == ["/a/0", "/a/1/b"])
        #expect(differences(["a": [1], "c": 3]) == ["/a"])
        #expect(differences(["a": [1, ["b": 2]]]) == [""])
    }
}
