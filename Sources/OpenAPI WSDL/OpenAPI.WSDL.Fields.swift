#if WSDL
    import OpenAPI

    extension OpenAPI.WSDL {

        struct Fields {

            private(set) var names: [String] = []

            private var schemas: [String: Object] = [:]

            private var required: Set<String> = []
        }
    }

    extension OpenAPI.WSDL.Fields {

        typealias Object = IETF.RFC.`8259`.Object

        var isEmpty: Bool { names.isEmpty }

        func holds(_ name: String) -> Bool { schemas[name] != nil }

        mutating func add(_ name: String, _ schema: Object, isRequired: Bool) {
            guard let held = schemas[name] else {
                names.append(name)
                schemas[name] = schema
                if isRequired { required.insert(name) }
                return
            }
            if held["type"]?.string != "array" { schemas[name] = Self.list(held) }
            if isRequired { required.insert(name) }
        }

        mutating func add(attribute name: String, _ schema: Object, isRequired: Bool) {
            guard holds(name) else { return add(name, schema, isRequired: isRequired) }
            var schema = schema
            var markup = schema["xml"]?.object ?? Object()
            if markup["name"] == nil { markup["name"] = .string(name) }
            schema["xml"] = .object(markup)
            add(name + "Attribute", schema, isRequired: isRequired)
        }

        static func list(_ item: Object) -> Object {
            var item = item
            var list = Object()
            list["type"] = "array"
            if let markup = item["xml"] {
                list["xml"] = markup
                item["xml"] = .none
            }
            list["items"] = .object(item)
            return list
        }

        var object: Object {
            var object = Object()
            object["type"] = "object"
            guard !isEmpty else {
                object["additionalProperties"] = false
                return object
            }
            var properties = Object()
            for name in names { properties[name] = schemas[name].map { .object($0) } }
            object["properties"] = .object(properties)
            let stated = names.filter(required.contains)
            if !stated.isEmpty { object["required"] = .array(.init(stated.map { .string($0) })) }
            return object
        }
    }
#endif
