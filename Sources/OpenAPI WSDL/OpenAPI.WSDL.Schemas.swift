#if WSDL
    import IETF_RFC_3987
    import OpenAPI
    import W3C_WSDL
    import W3C_XML_Schema_1
    import W3C_XML_Schema_2

    extension OpenAPI.WSDL {

        struct Schemas {

            let index: Index

            let formats: OpenAPI.Map<String>

            private let names: [Component: String]

            private let prefixes: [String: String]?

            private(set) var written = Object()

            private(set) var unread: [Unread] = []

            private var waiting: [(name: String, definition: Definition)] = []

            private var reached: Set<Component> = []
        }
    }

    extension OpenAPI.WSDL.Schemas {

        private enum Definition {

            case simple(OpenAPI.WSDL.Index.Held<W3C.XML.Schema.`2`.SimpleType>, within: QName)

            case complex(W3C.XML.Schema.`1`.ComplexType, in: W3C.XML.Schema.`1`.Schema)
        }
    }

    extension OpenAPI.WSDL.Schemas {

        typealias Object = IETF.RFC.`8259`.Object
        typealias QName = W3C.XML.Schema.`2`.QName
        typealias Fields = OpenAPI.WSDL.Fields

        init(_ index: OpenAPI.WSDL.Index, formats: OpenAPI.Map<String>, calls: Bool) {
            self.index = index
            self.formats = formats
            names = Self.names(index)
            prefixes = calls || !Self.isUniform(index) ? Self.prefixes(index) : nil
        }

        private static func names(_ index: OpenAPI.WSDL.Index) -> [Component: String] {
            var names: [Component: String] = [:]
            var used: Set<String> = []
            func give(_ component: Component, _ name: String) {
                var free = name
                var number = 1
                while !used.insert(free).inserted {
                    number += 1
                    free = "\(name)\(number)"
                }
                names[component] = free
            }
            for schema in index.schemas {
                for type in schema.complexTypes {
                    if let name = type.name { give(.type(QName(namespace: schema.target, local: name)), name) }
                }
                for type in schema.simpleTypes where !type.enumeration.isEmpty {
                    if let name = type.name { give(.type(QName(namespace: schema.target, local: name)), name) }
                }
            }
            for schema in index.schemas {
                for element in schema.elements {
                    guard case .complex? = element.type else { continue }
                    give(.element(QName(namespace: schema.target, local: element.name)), used.contains(element.name) ? element.name + "Element" : element.name)
                }
            }
            return names
        }

        private static func isUniform(_ index: OpenAPI.WSDL.Index) -> Bool {
            let holding = index.schemas.filter { !$0.elements.isEmpty || !$0.complexTypes.isEmpty || !$0.groups.isEmpty }
            guard Set(holding.map { $0.target?.value }).count <= 1 else { return false }
            return holding.allSatisfy { schema in
                let types =
                    schema.complexTypes
                    + schema.elements.compactMap { element in
                        if case .complex(let type)? = element.type { type } else { nil }
                    }
                return types.allSatisfy { isQualified($0, in: schema) }
                    && schema.groups.allSatisfy { $0.particle.map { isQualified($0, in: schema) } ?? true }
            }
        }

        private static func isQualified(_ type: W3C.XML.Schema.`1`.ComplexType, in schema: W3C.XML.Schema.`1`.Schema) -> Bool {
            switch type.content {
            case .empty, .simple: true
            case .particle(let particle): isQualified(particle, in: schema)
            case .complex(let derivation): derivation.particle.map { isQualified($0, in: schema) } ?? true
            }
        }

        private static func isQualified(_ particle: W3C.XML.Schema.`1`.Particle, in schema: W3C.XML.Schema.`1`.Schema) -> Bool {
            switch particle {
            case .element(let element, _):
                guard element.form ?? schema.elementForm == .qualified else { return false }
                if case .complex(let type)? = element.type { return isQualified(type, in: schema) }
                return true

            case .model(_, let particles, _): return particles.allSatisfy { isQualified($0, in: schema) }
            case .reference, .group, .any: return true
            }
        }

        private static func prefixes(_ index: OpenAPI.WSDL.Index) -> [String: String] {
            var prefixes: [String: String] = [:]
            for schema in index.schemas {
                guard let target = schema.target?.value, prefixes[target] == nil else { continue }
                prefixes[target] = "n\(prefixes.count + 1)"
            }
            return prefixes
        }
    }

    extension OpenAPI.WSDL.Schemas {

        func rooted(_ schema: Object, _ name: QName) -> Object {
            var markup = Object()
            markup["name"] = .string(name.local)
            if let namespace = name.namespace?.value {
                if let prefixes { markup["prefix"] = .string(prefixes[namespace] ?? "n0") }
                markup["namespace"] = .string(namespace)
            }
            var schema = schema
            schema["xml"] = .object(markup)
            return schema
        }

        func isEmpty(_ name: QName) -> Bool {
            let type: W3C.XML.Schema.`1`.ComplexType? =
                switch index.elements[name]?.component.type {
                case .complex(let type)?: type
                case .named(let name)?: index.complexTypes[name]?.component
                case .simple?, nil: nil
                }
            guard let type, type.attributes.isEmpty else { return false }
            switch type.content {
            case .empty, .particle(.model(_, [], _)): return true
            case .particle, .simple, .complex: return false
            }
        }

        mutating func element(_ name: QName) throws(OpenAPI.WSDL.Error) -> Object {
            guard let held = index.elements[name] else { throw .unresolved(name) }
            if held.component.isAbstract { leave(name.local, .abstract) }
            if case .complex(let type)? = held.component.type, let given = names[.element(name)] {
                return reference(.element(name), given, .complex(type, in: held.schema))
            }
            return try type(held.component.type, in: held.schema)
        }

        mutating func type(_ name: QName) throws(OpenAPI.WSDL.Error) -> Object {
            if let datatype = W3C.XML.Schema.`2`.Datatype(name) { return Self.schema(datatype) }
            if let held = index.simpleTypes[name] {
                let written = try simple(held.component, in: held.schema, within: [name])
                guard written["enum"] != nil, let given = names[.type(name)] else { return written }
                return reference(.type(name), given, .simple(held, within: name))
            }
            let written = try reference(complex: name)
            if index.complexTypes[name]?.component.isAbstract == true { leave(name.local, .abstract) }
            return written
        }

        mutating func finish() throws(OpenAPI.WSDL.Error) {
            while let next = waiting.popLast() {
                switch next.definition {
                case .simple(let held, let name):
                    var schema = try simple(held.component, in: held.schema, within: [name])
                    if schema["enum"]?.array?.count != 1 { schema["x-named"] = true }
                    written[next.name] = .object(schema)

                case .complex(let type, let schema): written[next.name] = .object(try complex(type, in: schema, named: next.name))
                }
            }
            for (type, _) in formats where !index.simpleTypes.keys.contains(where: { $0.local == type }) { throw .format(type) }
        }

        func free(_ name: String) -> String {
            let used = Set(names.values)
            var free = name
            while used.contains(free) { free += "s" }
            return free
        }

        mutating func add(_ schema: Object, named name: String) { written[name] = .object(schema) }

        private mutating func leave(_ name: String, _ reason: OpenAPI.WSDL.Unread.Reason) {
            let left = OpenAPI.WSDL.Unread(name, reason)
            if !unread.contains(left) { unread.append(left) }
        }

        private mutating func reference(complex name: QName) throws(OpenAPI.WSDL.Error) -> Object {
            guard let held = index.complexTypes[name], let given = names[.type(name)] else { throw .unresolved(name) }
            return reference(.type(name), given, .complex(held.component, in: held.schema))
        }

        private mutating func reference(_ component: Component, _ name: String, _ definition: Definition) -> Object {
            if reached.insert(component).inserted { waiting.append((name, definition)) }
            var schema = Object()
            schema["$ref"] = .string("#/components/schemas/\(name)")
            return schema
        }

        private mutating func type(_ definition: W3C.XML.Schema.`1`.TypeDefinition?, in schema: W3C.XML.Schema.`1`.Schema) throws(OpenAPI.WSDL.Error) -> Object {
            switch definition {
            case nil: Object()
            case .named(let name)?: try type(name)
            case .simple(let type)?: try simple(type, in: schema, within: [])
            case .complex(let type)?: try complex(type, in: schema, named: "a type within another")
            }
        }
    }

    extension OpenAPI.WSDL.Schemas {

        private static func schema(_ type: String, _ format: String? = nil) -> Object {
            var schema = Object()
            schema["type"] = .string(type)
            if let format { schema["format"] = .string(format) }
            return schema
        }

        private static func schema(_ datatype: W3C.XML.Schema.`2`.Datatype) -> Object {
            switch datatype {
            case .anyType: Object()
            case .boolean: schema("boolean")
            case .decimal: schema("string", "decimal")
            case .float, .double: schema("number")
            case .dateTime, .dateTimeStamp: schema("string", "date-time")
            case .date: schema("string", "date")
            case .time: schema("string", "time")
            case .base64Binary: schema("string", "byte")
            case .anyURI: schema("string", "uri")
            case .integer, .nonPositiveInteger, .negativeInteger, .nonNegativeInteger, .positiveInteger, .long: schema("integer", "int64")
            case .int, .short, .byte: schema("integer", "int32")
            case .unsignedLong: schema("integer", "uint64")
            case .unsignedInt, .unsignedShort, .unsignedByte: schema("integer", "uint32")

            case .anySimpleType, .anyAtomicType, .string, .duration, .yearMonthDuration, .dayTimeDuration, .gYearMonth, .gYear, .gMonthDay,
                .gDay, .gMonth, .hexBinary, .qName, .notation, .normalizedString, .token, .language, .nmtoken, .nmtokens, .name, .ncName,
                .id, .idref, .idrefs, .entity, .entities:
                schema("string")
            }
        }

        private func simple(
            _ type: W3C.XML.Schema.`2`.SimpleType,
            in schema: W3C.XML.Schema.`1`.Schema,
            within seen: Set<QName>
        ) throws(OpenAPI.WSDL.Error) -> Object {
            if let format = type.name.flatMap({ formats[$0] }) { return Self.schema("string", format) }
            switch type.variety {
            case .list, .union: return Self.schema("string")

            case .restriction(let base, _):
                var written: Object
                switch base {
                case .inline(let type): written = try simple(type, in: schema, within: seen)

                case .named(let name):
                    if let datatype = W3C.XML.Schema.`2`.Datatype(name) {
                        written = Self.schema(datatype)
                    } else {
                        guard !seen.contains(name), let held = index.simpleTypes[name] else { throw .unresolved(name) }
                        written = try simple(held.component, in: held.schema, within: seen.union([name]))
                    }
                }
                let values = type.enumeration
                guard !values.isEmpty, written["type"]?.string == "string", written["format"] == nil else { return written }
                written["enum"] = .array(.init(values.map { .string($0) }))
                return written
            }
        }
    }

    extension OpenAPI.WSDL.Schemas {

        private mutating func complex(
            _ type: W3C.XML.Schema.`1`.ComplexType,
            in schema: W3C.XML.Schema.`1`.Schema,
            named name: String
        ) throws(OpenAPI.WSDL.Error) -> Object {
            if type.isMixed { leave(name, .mixed) }
            var fields = Fields()
            var base: QName?
            switch type.content {
            case .empty: break
            case .particle(let particle): try add(particle, in: schema, to: &fields)

            case .complex(let derivation):
                let isKnown = W3C.XML.Schema.`2`.Datatype(derivation.base) == nil
                if derivation.method == .extension, isKnown { base = derivation.base }
                if let particle = derivation.particle { try add(particle, in: schema, to: &fields) }
                if derivation.method == .restriction, isKnown { try inherit(derivation.base, to: &fields, within: []) }

            case .simple(let derivation):
                if index.complexTypes[derivation.base] != nil {
                    base = derivation.base
                } else {
                    var text = try self.type(derivation.base)
                    text["xml"] = ["nodeType": "text"]
                    fields.add(Self.text(beside: type.attributes), text, isRequired: true)
                }
            }
            try add(type.attributes, in: schema, to: &fields, within: [])
            guard let base else { return fields.object }
            var parts: [IETF.RFC.`8259`.Value] = [.object(try reference(complex: base))]
            if !fields.isEmpty { parts.append(.object(fields.object)) }
            var written = Object()
            written["allOf"] = .array(.init(parts))
            return written
        }

        private static func text(beside items: [W3C.XML.Schema.`1`.Attribute.Item]) -> String {
            let isTaken = items.contains { item in
                if case .attribute(let attribute) = item { attribute.name.lowercased() == "value" } else { false }
            }
            return isTaken ? "content" : "value"
        }

        private mutating func add(
            _ particle: W3C.XML.Schema.`1`.Particle,
            in schema: W3C.XML.Schema.`1`.Schema,
            to fields: inout Fields,
            isOptional: Bool = false,
            isRepeated: Bool = false,
            within seen: Set<QName> = []
        ) throws(OpenAPI.WSDL.Error) {
            switch particle {
            case .any: return

            case .element(let element, let occurrence):
                let isQualified = element.form ?? schema.elementForm == .qualified
                let name = QName(namespace: isQualified ? schema.target : nil, local: element.name)
                let written = try type(element.type, in: schema)
                add(written, name, occurrence, to: &fields, isOptional: isOptional || element.isNillable, isRepeated: isRepeated)

            case .reference(let name, let occurrence):
                let isNillable = index.elements[name]?.component.isNillable == true
                add(try element(name), name, occurrence, to: &fields, isOptional: isOptional || isNillable, isRepeated: isRepeated)

            case .model(let compositor, let particles, let occurrence):
                let isChoice = compositor == .choice && particles.count > 1
                for particle in particles {
                    try add(
                        particle,
                        in: schema,
                        to: &fields,
                        isOptional: isOptional || isChoice || occurrence.isOptional,
                        isRepeated: isRepeated || occurrence.isRepeated,
                        within: seen
                    )
                }

            case .group(let name, let occurrence):
                guard !seen.contains(name), let held = index.groups[name] else { throw .unresolved(name) }
                guard let particle = held.component.particle else { return }
                try add(
                    particle,
                    in: held.schema,
                    to: &fields,
                    isOptional: isOptional || occurrence.isOptional,
                    isRepeated: isRepeated || occurrence.isRepeated,
                    within: seen.union([name])
                )
            }
        }

        private func add(
            _ schema: Object,
            _ name: QName,
            _ occurrence: W3C.XML.Schema.`1`.Occurrence,
            to fields: inout Fields,
            isOptional: Bool,
            isRepeated: Bool
        ) {
            if occurrence.maximum == 0 { return }
            var schema = schema
            if let namespace = name.namespace?.value, let prefix = prefixes?[namespace] {
                schema["xml"] = ["prefix": .string(prefix), "namespace": .string(namespace)]
            }
            if isRepeated || occurrence.isRepeated { schema = Fields.list(schema) }
            fields.add(name.local, schema, isRequired: !isOptional && !occurrence.isOptional)
        }

        private mutating func inherit(_ name: QName, to fields: inout Fields, within seen: Set<QName>) throws(OpenAPI.WSDL.Error) {
            guard !seen.contains(name), let held = index.complexTypes[name] else { throw .unresolved(name) }
            try add(held.component.attributes, in: held.schema, to: &fields, within: [])
            guard case .complex(let derivation) = held.component.content, W3C.XML.Schema.`2`.Datatype(derivation.base) == nil else { return }
            try inherit(derivation.base, to: &fields, within: seen.union([name]))
        }

        private mutating func add(
            _ items: [W3C.XML.Schema.`1`.Attribute.Item],
            in schema: W3C.XML.Schema.`1`.Schema,
            to fields: inout Fields,
            within seen: Set<QName>
        ) throws(OpenAPI.WSDL.Error) {
            for item in items {
                switch item {
                case .any: continue

                case .attribute(let attribute):
                    guard attribute.use != .prohibited else { continue }
                    var markup: Object = ["attribute": true]
                    if attribute.form ?? schema.attributeForm == .qualified, let namespace = schema.target?.value {
                        markup["prefix"] = .string(prefix(of: namespace))
                        markup["namespace"] = .string(namespace)
                    }
                    try add(attribute, in: schema, markup, isRequired: attribute.use == .required, to: &fields)

                case .reference(let name, let use):
                    guard use != .prohibited else { continue }
                    if name.namespace?.value == "http://www.w3.org/XML/1998/namespace" {
                        var written = Self.schema("string")
                        written["xml"] = ["attribute": true, "prefix": "xml"]
                        fields.add(attribute: name.local, written, isRequired: use == .required)
                        continue
                    }
                    guard let held = index.attributes[name] else { throw .unresolved(name) }
                    var markup: Object = ["attribute": true]
                    if let namespace = name.namespace?.value {
                        markup["prefix"] = .string(prefix(of: namespace))
                        markup["namespace"] = .string(namespace)
                    }
                    try add(held.component, in: held.schema, markup, isRequired: use == .required, to: &fields)

                case .group(let name):
                    guard !seen.contains(name), let held = index.attributeGroups[name] else { throw .unresolved(name) }
                    try add(held.component.attributes, in: held.schema, to: &fields, within: seen.union([name]))
                }
            }
        }

        private func prefix(of namespace: String) -> String { prefixes?[namespace] ?? "n1" }

        private mutating func add(
            _ attribute: W3C.XML.Schema.`1`.Attribute,
            in schema: W3C.XML.Schema.`1`.Schema,
            _ markup: Object,
            isRequired: Bool,
            to fields: inout Fields
        ) throws(OpenAPI.WSDL.Error) {
            var written = attribute.type == nil ? Self.schema("string") : try type(attribute.type, in: schema)
            written["xml"] = .object(markup)
            if !fields.holds(attribute.name) || !fields.holds(attribute.name + "Attribute") {
                fields.add(attribute: attribute.name, written, isRequired: isRequired)
            }
        }
    }
#endif
