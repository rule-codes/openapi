#if WSDL
    import IETF_RFC_3987
    import OpenAPI
    import W3C_WSDL
    import W3C_XML_Schema_1
    import W3C_XML_Schema_2

    extension OpenAPI.WSDL {

        struct Index {

            private(set) var schemas: [W3C.XML.Schema.`1`.Schema] = []

            private(set) var services: [W3C.WSDL.Service] = []

            private(set) var messages: [QName: W3C.WSDL.Message] = [:]

            private(set) var portTypes: [QName: W3C.WSDL.PortType] = [:]

            private(set) var bindings: [QName: W3C.WSDL.Binding] = [:]

            private(set) var elements: [QName: Held<W3C.XML.Schema.`1`.Element>] = [:]

            private(set) var attributes: [QName: Held<W3C.XML.Schema.`1`.Attribute>] = [:]

            private(set) var simpleTypes: [QName: Held<W3C.XML.Schema.`2`.SimpleType>] = [:]

            private(set) var complexTypes: [QName: Held<W3C.XML.Schema.`1`.ComplexType>] = [:]

            private(set) var groups: [QName: Held<W3C.XML.Schema.`1`.Group>] = [:]

            private(set) var attributeGroups: [QName: Held<W3C.XML.Schema.`1`.Attribute.Group>] = [:]
        }
    }

    extension OpenAPI.WSDL.Index {

        typealias QName = W3C.XML.Schema.`2`.QName

        init(_ documents: [W3C.WSDL.Document]) {
            for document in documents {
                let name = { (local: String) in QName(namespace: document.target, local: local) }
                services += document.services
                for message in document.messages { messages[name(message.name)] = message }
                for portType in document.portTypes { portTypes[name(portType.name)] = portType }
                for binding in document.bindings { bindings[name(binding.name)] = binding }
                for schema in document.schemas { add(schema) }
            }
        }

        private mutating func add(_ schema: W3C.XML.Schema.`1`.Schema) {
            let number = schemas.count
            schemas.append(schema)
            let name = { (local: String) in QName(namespace: schema.target, local: local) }
            for element in schema.elements { elements[name(element.name)] = Held(element, in: number) }
            for attribute in schema.attributes { attributes[name(attribute.name)] = Held(attribute, in: number) }
            for type in schema.simpleTypes { if let local = type.name { simpleTypes[name(local)] = Held(type, in: number) } }
            for type in schema.complexTypes { if let local = type.name { complexTypes[name(local)] = Held(type, in: number) } }
            for group in schema.groups { groups[name(group.name)] = Held(group, in: number) }
            for group in schema.attributeGroups { attributeGroups[name(group.name)] = Held(group, in: number) }
        }
    }
#endif
