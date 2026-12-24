extension OpenAPI {

    struct Fields {

        private var members: OpenAPI.Map<IETF.RFC.`8259`.Value>

        private let location: JSON_Schema.Location
    }
}

extension OpenAPI.Fields {

    init() {
        self.init(members: [:], location: JSON_Schema.Location())
    }

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        self.init(members: try OpenAPI.Map(value, at: location), location: location)
    }

    var rest: OpenAPI.Map<IETF.RFC.`8259`.Value> { members }

    var json: IETF.RFC.`8259`.Value { members.json }

    mutating func take<Element: OpenAPI.Node>(_ name: String) throws(OpenAPI.Error) -> Element? {
        guard let value = members.remove(name) else { return nil }
        return try Element(value, at: location.appending(name))
    }

    mutating func require<Element: OpenAPI.Node>(_ name: String) throws(OpenAPI.Error) -> Element {
        guard let element: Element = try take(name) else { throw .missing(name, at: location) }
        return element
    }

    mutating func put<Element: OpenAPI.Node>(_ name: String, _ element: Element?) {
        if let element { members[name] = element.json }
    }

    mutating func put<Element: OpenAPI.Node>(_ map: OpenAPI.Map<Element>) {
        for (name, element) in map { members[name] = element.json }
    }
}
