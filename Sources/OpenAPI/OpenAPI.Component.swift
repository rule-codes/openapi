extension OpenAPI {

    public enum Component<Element: Sendable & Hashable>: Sendable, Hashable {

        case inline(Element)

        case reference(OpenAPI.Reference)
    }
}

extension OpenAPI.Component: OpenAPI.Node where Element: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        self =
            if value["$ref"] == nil {
                .inline(try Element(value, at: location))
            } else {
                .reference(try OpenAPI.Reference(value, at: location))
            }
    }

    var json: IETF.RFC.`8259`.Value {
        switch self {
        case .inline(let element): element.json
        case .reference(let reference): reference.json
        }
    }
}
