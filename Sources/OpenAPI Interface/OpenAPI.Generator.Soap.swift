extension OpenAPI.Generator {

    enum Soap: String {

        case v1_1 = "1.1"

        case v1_2 = "1.2"
    }
}

extension OpenAPI.Generator.Soap {

    init?(_ value: IETF.RFC.`8259`.Value) {
        guard let edition = value.object?["version"]?.string.flatMap(Self.init(rawValue:)) else { return nil }
        self = edition
    }

    private var edition: String { "W3C.SOAP.Edition.\(self)" }

    var envelope: String { "\(edition).envelope" }

    var header: String { "\(edition).header" }

    var body: String { "\(edition).body" }
}
