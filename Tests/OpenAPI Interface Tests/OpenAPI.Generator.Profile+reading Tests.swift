import OpenAPI_Interface
import Path
import Testing

@Suite struct `OpenAPI.Generator.Profile+reading Tests` {}

extension `OpenAPI.Generator.Profile+reading Tests` {

    typealias Read = `OpenAPI.Generator.Profile Tests`

    static func refused(_ entries: String) throws -> JSON_Schema.Location? {
        do {
            _ = try Read.profile(#"{"namespace": "Shop", \#(entries)}"#)
            return nil
        } catch OpenAPI.Error.unexpected(_, let place) {
            return place
        }
    }
}

extension `OpenAPI.Generator.Profile+reading Tests` {

    @Test
    func `the entries that hold names and switches are read as they stand`() throws {
        let profile = try Read.profile(
            #"""
            {"namespace": "Shop", "typesModule": "Shop Values", "records": ["order"], "placeholders": ["/example"], "reserved": ["path"],
             "addresses": ["url"], "arguments": true, "shared": true, "directions": true, "typesShare": 60, "contractsShare": 70, "files": 80, "spelling": {"verb": ":"},
             "wsdl": {"file": "shop.wsdl", "service": "Shop", "port": "Soap", "formats": {"when": "date"}, "parameters": [{"name": "a"}], "omitted": ["Trace"]},
             "deprecations": {"Item": {"note": "Use title."}}}
            """#
        )
        var expected = OpenAPI.Generator.Profile(namespace: "Shop", typesModule: "Shop Values")
        expected.records = ["order"]
        expected.placeholders = ["/example"]
        expected.reserved = ["path"]
        expected.addresses = ["url"]
        expected.arguments = true
        expected.shared = true
        expected.directions = true
        expected.typesShare = 60
        expected.contractsShare = 70
        expected.files = 80
        expected.spelling.verb = ":"
        expected.wsdl = .init(file: "shop.wsdl", name: "Shop", port: "Soap", formats: ["when": "date"], parameters: [["name": "a"]], omitted: ["Trace"])
        expected.deprecations = ["Item": ["note": "Use title."]]

        #expect(profile == expected)
        #expect(try Read.profile(#"{"namespace": "Shop", "wsdl": {"file": "a"}}"#).wsdl == .init(file: "a"))
    }

    @Test
    func `the streams of a profile are read with their ends and their switches`() throws {
        let profile = try Read.profile(
            #"""
            {"namespace": "Shop", "streams": {
              "GET /a": false, "GET /b": {"kind": "lines", "part": "Part", "end": "[DONE]", "switch": "stream"},
              "GET /c": {"end": {"done": true}, "switch": {"mode": "live"}}, "GET /d": {"end": {"state": ["done", "failed"]}}}}
            """#
        )

        #expect(
            profile.streams == [
                "GET /a": .init(isOmitted: true),
                "GET /b": .init(kind: .lines, part: "Part", end: .word("[DONE]"), mark: .init("stream")),
                "GET /c": .init(end: .part("done", [true]), mark: .init("mode", value: "live")),
                "GET /d": .init(end: .part("state", ["done", "failed"])),
            ]
        )
    }

    @Test(arguments: [
        (#""outside": ["/a", "b"]"#, "/outside/1"), (#""root": "v1""#, "/root"), (#""parameters": []"#, "/parameters"), (#""headers": {"a": null, "b": 1}"#, "/headers/b"),
        (#""fileCorrections": {"a.json": 1}"#, "/fileCorrections/a.json"), (#""copies": {"a": ""}"#, "/copies/a"), (#""corrections": []"#, "/corrections"), (#""arguments": 1"#, "/arguments"),
        (#""shared": "yes""#, "/shared"), (#""directions": 1"#, "/directions"), (#""typesShare": 0"#, "/typesShare"), (#""files": 0"#, "/files"), (#""typesShare": 101"#, "/typesShare"),
        (#""contractsShare": 0"#, "/contractsShare"), (#""contractsShare": 101"#, "/contractsShare"),
        (#""spelling": {"separator": "ab"}"#, "/spelling/separator"), (#""spelling": {"verb": ""}"#, "/spelling/verb"),
        (#""streams": {"a": {"kind": "x"}}"#, "/streams/a/kind"), (#""streams": {"a": {"x": "y"}}"#, "/streams/a/x"), (#""streams": {"a": {"end": {}}}"#, "/streams/a/end"),
        (#""streams": {"a": {"end": {"b": 1}}}"#, "/streams/a/end/b"), (#""streams": {"a": {"end": {"b": []}}}"#, "/streams/a/end/b"),
        (#""streams": {"a": {"switch": {"b": "c", "d": "e"}}}"#, "/streams/a/switch"), (#""graphql": {"schema": "a", "path": "b"}"#, "/graphql/path"),
        (#""wsdl": {"file": ""}"#, "/wsdl/file"), (#""wsdl": {"parameters": 1}"#, "/wsdl/parameters"), (#""wsdl": {"x": 1}"#, "/wsdl/x"),
    ])
    func `an entry of another shape is refused at its place`(entry: String, place: String) throws {
        #expect(try Self.refused(entry) == JSON_Schema.Location(place))
    }

    @Test
    func `an entry that needs a member names it where it is missing`() throws {
        #expect(throws: OpenAPI.Error.missing("schema", at: JSON_Schema.Location(["graphql"]))) {
            try Read.profile(#"{"namespace": "Shop", "graphql": {"path": "/graphql"}}"#)
        }
        #expect(throws: OpenAPI.Error.missing("path", at: JSON_Schema.Location(["graphql"]))) {
            try Read.profile(#"{"namespace": "Shop", "graphql": {"schema": "schema.graphqls"}}"#)
        }
        #expect(throws: OpenAPI.Error.missing("file", at: JSON_Schema.Location(["wsdl"]))) { try Read.profile(#"{"namespace": "Shop", "wsdl": {}}"#) }
    }

    @Test
    func `a record's placeholders are read and written, and an entry it does not know is refused`() throws {
        let record = OpenAPI.Generator.Record(placeholders: ["/info/example"])

        #expect(record.value["placeholders"] == ["/info/example"])
        #expect(try OpenAPI.Generator.Record(record.value) == record)
        #expect(throws: OpenAPI.Error.unexpected(1, at: JSON_Schema.Location(["names"]))) { try OpenAPI.Generator.Record(["names": 1]) }
    }
}

extension `OpenAPI.Generator.Profile+reading Tests` {

    @Test(arguments: [
        (#""types": 1"#, "/types"), (#""types": {"a": 1}"#, "/types/a"), (#""types": {"a": "A", "a": "B"}"#, "/types/a"), (#""records": "a""#, "/records"),
        (#""records": ["a", 1]"#, "/records"),
    ])
    func `a list or a map of texts that holds something else is refused at its place`(entry: String, place: String) throws {
        #expect(try Self.refused(entry) == JSON_Schema.Location(place))
    }
}
