extension OpenAPI.Generator.Route {

    struct Soap {

        let edition: OpenAPI.Generator.Soap

        let action: String
    }
}

extension OpenAPI.Generator.Route.Soap {

    init?(_ value: IETF.RFC.`8259`.Value) {
        guard let edition = OpenAPI.Generator.Soap(value) else { return nil }
        self.init(edition: edition, action: value.object?["action"]?.string ?? "")
    }

    var header: String? {
        guard edition == .v1_1 else { return nil }
        let value = OpenAPI.Generator.Name.literal("\"\(action)\"")
        return "HTTP.Header.Exact<HTTP.Router.Request>(.init(unchecked: \"SOAPAction\"), .init(unchecked: \(value)))"
    }

    var parameters: String {
        guard edition == .v1_2, !action.isEmpty else { return "" }
        return ", parameters: [(\"action\", \(OpenAPI.Generator.Name.literal(action)))]"
    }
}
