extension JSON_Schema: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        do throws(JSON_Schema.Error) {
            try self.init(value)
        } catch {
            throw .schema(error, at: location)
        }
    }

    var json: IETF.RFC.`8259`.Value { value }
}
