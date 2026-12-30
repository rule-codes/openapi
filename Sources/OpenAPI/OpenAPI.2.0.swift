extension OpenAPI {

    struct `2.0` {

        private var root: OpenAPI.`2.0`.Object

        private let consumes: [String]

        private let produces: [String]

        private let parameters: OpenAPI.`2.0`.Object

        init(_ value: IETF.RFC.`8259`.Value) throws(OpenAPI.Error) {
            root = try OpenAPI.`2.0`.Object(value, at: JSON_Schema.Location())
            let version: IETF.RFC.`8259`.Value = try root.require("swagger")
            guard version == "2.0" else { throw .unexpected(version, at: JSON_Schema.Location(["swagger"])) }
            consumes = try root.texts("consumes")
            produces = try root.texts("produces")
            parameters = try root.object("parameters")
        }
    }
}

extension OpenAPI.`2.0` {

    func converted() throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        var root = root
        var result = OpenAPI.`2.0`.Object()
        result["openapi"] = "3.0.3"
        result["info"] = try root.require("info")
        for (name, value) in try servers(taking: &root) { result[name] = value }
        result["paths"] = .object(try paths(addresses(taking: &root)).members)
        var components = OpenAPI.`2.0`.Object()
        var schemas = OpenAPI.`2.0`.Object()
        for (name, schema) in try root.object("definitions").members {
            schemas[name] = Self.schema(schema)
        }
        components.put("schemas", schemas)
        var shared = OpenAPI.`2.0`.Object()
        var bodies = OpenAPI.`2.0`.Object()
        for (name, value) in parameters.members {
            let location = JSON_Schema.Location(["parameters", name])
            let parameter = try OpenAPI.`2.0`.Object(value, at: location)
            switch parameter["in"]?.string {
            case "body": bodies[name] = try body(parameter, consumes: consumes)
            case "formData": continue
            default: shared[name] = try Self.parameter(parameter)
            }
        }
        components.put("parameters", shared)
        components.put("requestBodies", bodies)
        var replies = OpenAPI.`2.0`.Object()
        for (name, value) in try root.object("responses").members {
            replies[name] = try response(value, produces: produces, at: JSON_Schema.Location(["responses", name]))
        }
        components.put("responses", replies)
        var schemes = OpenAPI.`2.0`.Object()
        for (name, value) in try root.object("securityDefinitions").members {
            schemes[name] = try Self.scheme(value, at: JSON_Schema.Location(["securityDefinitions", name]))
        }
        components.put("securitySchemes", schemes)
        result.put("components", components)
        for (name, value) in root.members { result[name] = value }
        return .object(result.members)
    }

    private func servers(taking root: inout OpenAPI.`2.0`.Object) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Object {
        var result = OpenAPI.`2.0`.Object()
        let host = root.take("host")?.string
        let base = root.take("basePath")?.string ?? ""
        let schemes = try root.texts("schemes")
        if let host {
            let servers = (schemes.isEmpty ? ["https"] : schemes).map { scheme -> IETF.RFC.`8259`.Value in
                ["url": .string("\(scheme)://\(host)\(base)")]
            }
            result["servers"] = .array(IETF.RFC.`8259`.Array(servers))
        } else {
            if !base.isEmpty { result["servers"] = [["url": .string(base)]] }
            if !schemes.isEmpty { result["x-schemes"] = .array(IETF.RFC.`8259`.Array(schemes.map { .string($0) })) }
        }
        return result.members
    }

    private func addresses(taking root: inout OpenAPI.`2.0`.Object) throws(OpenAPI.Error) -> OpenAPI.`2.0`.Object {
        var result = try root.object("paths")
        let further = try root.object("x-ms-paths")
        _ = root.take("x-ms-paths")
        for (text, item) in further.members {
            let address = Self.address(text)
            guard result[address] == nil else { throw .unexpected(.string(text), at: JSON_Schema.Location(["x-ms-paths"])) }
            result[address] = item
        }
        return result
    }

    private static func address(_ text: String) -> String {
        guard !text.contains("#") else { return text }
        let start = text.prefix { $0 != "?" }
        let path = start.hasPrefix("/") ? String(start) : "/" + start
        var sent: [Substring] = []
        var mark: Substring?
        for pair in text.dropFirst(start.count).dropFirst().split(separator: "&") {
            if pair.hasPrefix("_overload=") {
                mark = pair.dropFirst("_overload=".count)
            } else if !pair.contains("=") {
                mark = pair
            } else {
                sent.append(pair)
            }
        }
        return path + (sent.isEmpty ? "" : "?" + sent.joined(separator: "&")) + (mark.map { "#" + $0 } ?? "")
    }

    private func paths(_ paths: OpenAPI.`2.0`.Object) throws(OpenAPI.Error) -> OpenAPI.`2.0`.Object {
        var result = OpenAPI.`2.0`.Object()
        for (path, value) in paths.members {
            guard !path.hasPrefix("x-") else {
                result[path] = value
                continue
            }
            let location = JSON_Schema.Location(["paths", path])
            var item = try OpenAPI.`2.0`.Object(value, at: location)
            let common = try item.list("parameters")
            var converted = OpenAPI.`2.0`.Object()
            var inherited: [IETF.RFC.`8259`.Value] = []
            var bodies: [IETF.RFC.`8259`.Value] = []
            for parameter in common {
                if try resolved(parameter, at: location).isBody {
                    bodies.append(parameter)
                } else {
                    inherited.append(try reference(parameter, at: location))
                }
            }
            for method in OpenAPI.Method.allCases {
                guard let operation = item.take(method.rawValue) else { continue }
                converted[method.rawValue] = try self.operation(
                    operation,
                    inheriting: bodies,
                    at: location.appending(method.rawValue)
                )
            }
            if !inherited.isEmpty { converted["parameters"] = .array(IETF.RFC.`8259`.Array(inherited)) }
            for (name, member) in item.members { converted[name] = member }
            result[path] = .object(converted.members)
        }
        return result
    }

    private func operation(
        _ value: IETF.RFC.`8259`.Value,
        inheriting common: [IETF.RFC.`8259`.Value],
        at location: JSON_Schema.Location
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        var operation = try OpenAPI.`2.0`.Object(value, at: location)
        let consumed = operation["consumes"] == nil ? consumes : try operation.texts("consumes")
        let produced = operation["produces"] == nil ? produces : try operation.texts("produces")
        _ = operation.take("consumes")
        _ = operation.take("produces")
        var result = OpenAPI.`2.0`.Object()
        var parameters: [IETF.RFC.`8259`.Value] = []
        var body: IETF.RFC.`8259`.Value?
        var fields: [OpenAPI.`2.0`.Object] = []
        var own: Set<[IETF.RFC.`8259`.Value?]> = []
        let declared = try operation.list("parameters")
        for parameter in declared {
            let resolved = try resolved(parameter, at: location)
            own.insert(resolved.key)
        }
        var inherited: [IETF.RFC.`8259`.Value] = []
        for parameter in common {
            if try !own.contains(resolved(parameter, at: location).key) { inherited.append(parameter) }
        }
        for parameter in inherited + declared {
            let resolved = try resolved(parameter, at: location)
            switch resolved["in"]?.string {
            case "body":
                body =
                    if consumed == consumes, let target = parameter["$ref"]?.string {
                        ["$ref": .string(Self.moved(target, from: "#/parameters/", to: "#/components/requestBodies/"))]
                    } else {
                        try self.body(resolved, consumes: consumed)
                    }

            case "formData":
                fields.append(resolved)

            default:
                parameters.append(try reference(parameter, at: location))
            }
        }
        if !fields.isEmpty { body = try Self.form(fields, consumes: consumed) }
        if !parameters.isEmpty { result["parameters"] = .array(IETF.RFC.`8259`.Array(parameters)) }
        if let body { result["requestBody"] = body }
        var responses = OpenAPI.`2.0`.Object()
        for (status, response) in try operation.object("responses").members {
            if status.hasPrefix("x-") {
                responses[status] = response
            } else {
                let bodiless = status == "204" || status == "205"
                responses[status] = try self.response(response, produces: produced, bodiless: bodiless, at: location.appending(status))
            }
        }
        result["responses"] = .object(responses.members)
        if let schemes = operation.take("schemes") { result["x-schemes"] = schemes }
        for (name, member) in operation.members { result[name] = member }
        return .object(result.members)
    }

    private func resolved(
        _ parameter: IETF.RFC.`8259`.Value,
        at location: JSON_Schema.Location
    ) throws(OpenAPI.Error) -> OpenAPI.`2.0`.Object {
        guard let target = parameter["$ref"]?.string else { return try OpenAPI.`2.0`.Object(parameter, at: location) }
        guard target.hasPrefix("#/parameters/"), let path = JSON_Schema.Location(String(target.dropFirst("#/parameters".count))),
            let value = parameters[path.tokens.joined(separator: "/")]
        else { throw .unexpected(.string(target), at: location.appending("parameters")) }
        return try OpenAPI.`2.0`.Object(value, at: location)
    }

    private static func moved(_ target: String, from section: String, to component: String) -> String {
        target.split(separator: section, omittingEmptySubsequences: false).joined(separator: component)
    }

    private func reference(
        _ parameter: IETF.RFC.`8259`.Value,
        at location: JSON_Schema.Location
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        if let target = parameter["$ref"]?.string {
            return ["$ref": .string(Self.moved(target, from: "#/parameters/", to: "#/components/parameters/"))]
        }
        return try Self.parameter(OpenAPI.`2.0`.Object(parameter, at: location))
    }

    private func body(
        _ parameter: OpenAPI.`2.0`.Object,
        consumes: [String]
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        var parameter = parameter
        var result = OpenAPI.`2.0`.Object()
        _ = parameter.take("in")
        let schema = Self.schema(try parameter.require("schema"))
        var content = OpenAPI.`2.0`.Object()
        for type in consumes.isEmpty ? ["application/json"] : consumes {
            content[type == "*/*" && schema["type"] != "string" ? "application/json" : type] = ["schema": schema]
        }
        if let description = parameter.take("description") { result["description"] = description }
        if let required = parameter.take("required") { result["required"] = required }
        result["content"] = .object(content.members)
        if let name = parameter.take("name") { result["x-name"] = name }
        for (name, member) in parameter.members { result[name] = member }
        return .object(result.members)
    }

    private func response(
        _ value: IETF.RFC.`8259`.Value,
        produces: [String],
        bodiless: Bool = false,
        at location: JSON_Schema.Location
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        if let target = value["$ref"]?.string {
            return ["$ref": .string(Self.moved(target, from: "#/responses/", to: "#/components/responses/"))]
        }
        var response = try OpenAPI.`2.0`.Object(value, at: location)
        var result = OpenAPI.`2.0`.Object()
        result["description"] = response.take("description") ?? ""
        var headers = OpenAPI.`2.0`.Object()
        for (name, header) in try response.object("headers").members {
            var header = try OpenAPI.`2.0`.Object(header, at: location.appending(name))
            var converted = OpenAPI.`2.0`.Object()
            if let description = header.take("description") { converted["description"] = description }
            converted["schema"] = Self.schema(taking: &header)
            for (name, member) in header.members { converted[name] = member }
            headers[name] = .object(converted.members)
        }
        result.put("headers", headers)
        let examples = try response.object("examples")
        var content = OpenAPI.`2.0`.Object()
        if let schema = response.take("schema").map(Self.schema) {
            for type in produces.isEmpty ? ["application/json"] : produces {
                var media: OpenAPI.`2.0`.Object = OpenAPI.`2.0`.Object()
                media["schema"] = schema
                media["example"] = examples[type]
                content[type] = .object(media.members)
            }
        }
        for (type, example) in examples.members where content[type] == nil && !bodiless {
            content[type] = ["example": example]
        }
        result.put("content", content)
        for (name, member) in response.members { result[name] = member }
        return .object(result.members)
    }

    private static func parameter(_ parameter: OpenAPI.`2.0`.Object) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        var parameter = parameter
        var result = OpenAPI.`2.0`.Object()
        for name in ["name", "in", "description", "required", "allowEmptyValue"] {
            if let value = parameter.take(name) { result[name] = value }
        }
        let format = parameter.take("collectionFormat")?.string
        if parameter["type"]?.string == "array" {
            let place = result["in"]?.string
            switch format ?? "csv" {
            case "multi":
                result["style"] = "form"
                result["explode"] = true

            case "csv":
                result["style"] = place == "query" ? "form" : "simple"
                result["explode"] = false

            case "ssv":
                result["style"] = "spaceDelimited"
                result["explode"] = false

            case "pipes":
                result["style"] = "pipeDelimited"
                result["explode"] = false

            case let other:
                result["x-collectionFormat"] = .string(other)
            }
        }
        if parameter["content"] == nil { result["schema"] = schema(taking: &parameter) }
        for (name, member) in parameter.members { result[name] = member }
        return .object(result.members)
    }

    private static func form(
        _ parameters: [OpenAPI.`2.0`.Object],
        consumes: [String]
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        var properties = OpenAPI.`2.0`.Object()
        var encoding = OpenAPI.`2.0`.Object()
        var required: [IETF.RFC.`8259`.Value] = []
        var files = false
        for var parameter in parameters {
            _ = parameter.take("in")
            guard let name = parameter.take("name")?.string else {
                throw .missing("name", at: JSON_Schema.Location(["parameters"]))
            }
            if parameter["type"]?.string == "file" { files = true }
            if parameter.take("required") == true { required.append(.string(name)) }
            let description = parameter.take("description")
            if parameter.take("collectionFormat")?.string == "multi" { encoding[name] = ["style": "form", "explode": true] }
            var property = try OpenAPI.`2.0`.Object(schema(taking: &parameter), at: JSON_Schema.Location(["parameters", name]))
            property["description"] = description
            for (key, member) in parameter.members { property[key] = member }
            properties[name] = .object(property.members)
        }
        var schema = OpenAPI.`2.0`.Object()
        schema["type"] = "object"
        schema["properties"] = .object(properties.members)
        if !required.isEmpty { schema["required"] = .array(IETF.RFC.`8259`.Array(required)) }
        var media = OpenAPI.`2.0`.Object()
        media["schema"] = .object(schema.members)
        media.put("encoding", encoding)
        let multipart = files || consumes.contains("multipart/form-data")
        var content = OpenAPI.`2.0`.Object()
        content[multipart ? "multipart/form-data" : "application/x-www-form-urlencoded"] = .object(media.members)
        var result = OpenAPI.`2.0`.Object()
        result["content"] = .object(content.members)
        if !required.isEmpty { result["required"] = true }
        return .object(result.members)
    }

    private static func schema(taking parameter: inout OpenAPI.`2.0`.Object) -> IETF.RFC.`8259`.Value {
        var schema = OpenAPI.`2.0`.Object()
        let keywords = [
            "type", "format", "items", "enum", "default", "maximum", "exclusiveMaximum", "minimum", "exclusiveMinimum",
            "maxLength", "minLength", "pattern", "maxItems", "minItems", "uniqueItems", "multipleOf", "x-nullable", "x-sensitive",
        ]
        for name in keywords {
            if let value = parameter.take(name) { schema[name] = value }
        }
        return Self.schema(.object(schema.members))
    }

    private static func schema(_ value: IETF.RFC.`8259`.Value) -> IETF.RFC.`8259`.Value {
        guard case .object(let object) = value else { return value }
        var result = OpenAPI.`2.0`.Object()
        for (name, member) in object {
            switch name {
            case "$ref":
                result[name] = member.string.map { .string(moved($0, from: "#/definitions/", to: "#/components/schemas/")) } ?? member

            case "properties", "patternProperties":
                guard case .object(let properties) = member else {
                    result[name] = member
                    continue
                }
                result[name] = .object(IETF.RFC.`8259`.Object(properties.map { (key: $0.key, value: schema($0.value)) }))

            case "items", "additionalProperties", "allOf", "anyOf", "oneOf", "not":
                if case .array(let elements) = member {
                    result[name] = .array(IETF.RFC.`8259`.Array(elements.map(schema)))
                } else {
                    result[name] = schema(member)
                }

            case "discriminator":
                result[name] = member.string.map { ["propertyName": .string($0)] } ?? member

            case "xml":
                guard var markup = member.object, markup["x-ms-text"] == true else {
                    result[name] = member
                    continue
                }
                markup["x-ms-text"] = .none
                markup["nodeType"] = "text"
                result[name] = .object(markup)

            case "x-nullable":
                result["nullable"] = member

            case "collectionFormat":
                result["x-collectionFormat"] = member

            default:
                result[name] = member
            }
        }
        if result["type"]?.string == "file" {
            result["type"] = "string"
            result["format"] = "binary"
        }
        return .object(result.members)
    }

    private static func scheme(
        _ value: IETF.RFC.`8259`.Value,
        at location: JSON_Schema.Location
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        var scheme = try OpenAPI.`2.0`.Object(value, at: location)
        let type: IETF.RFC.`8259`.Value = try scheme.require("type")
        var result = OpenAPI.`2.0`.Object()
        switch type.string {
        case "basic":
            result["type"] = "http"
            result["scheme"] = "basic"

        case "oauth2":
            result["type"] = "oauth2"
            let name =
                switch try scheme.require("flow").string {
                case "implicit": "implicit"
                case "password": "password"
                case "application": "clientCredentials"
                case "accessCode": "authorizationCode"
                default: throw .unexpected(value, at: location.appending("flow"))
                }
            var flow = OpenAPI.`2.0`.Object()
            flow["authorizationUrl"] = scheme.take("authorizationUrl")
            flow["tokenUrl"] = scheme.take("tokenUrl")
            flow["scopes"] = scheme.take("scopes") ?? [:]
            result["flows"] = .object(IETF.RFC.`8259`.Object([(key: name, value: .object(flow.members))]))

        default:
            result["type"] = type
        }
        for (name, member) in scheme.members { result[name] = member }
        return .object(result.members)
    }
}
