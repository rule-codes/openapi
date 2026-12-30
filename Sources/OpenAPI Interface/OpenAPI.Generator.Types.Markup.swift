extension OpenAPI.Generator.Types {

    func enveloped(_ schema: JSON_Schema, _ coder: String, as tag: String) throws(OpenAPI.Error) -> (coder: String, tag: String) {
        let markup = try schemas.markup(schema)
        guard let soap = markup.soap, soap.part != .envelope else { return (coder, tag) }
        let within = markup.surrounding.map { ", within: \($0)" } ?? ""
        return ("XML.Coder(XML.Member(\(tag), \(coder)\(within)))", soap.edition.envelope)
    }

    mutating func coder(_ schema: JSON_Schema, _ type: String, _ encoding: Encoding) throws(OpenAPI.Error) -> String {
        guard type.hasPrefix("[") else {
            guard encoding == .xml, profile.known.contains(where: { $0.type == type }) else {
                return encoding.coder(type)
            }
            return "XML.Coder(form: \(type).self)"
        }
        let shape = try schemas.shape(schema)
        if shape.properties.isEmpty {
            let members = try schemas.alternatives(shape).members
            if members.count == 1 { return try coder(members[0], type, encoding) }
        }
        let markup = try schemas.markup(schema)
        let text = JSON_Schema.object(JSON_Schema.Object([.type(.one(.string))]))
        if type.hasPrefix("[String: ") {
            let value = try coder(shape.additional ?? text, String(type.dropFirst(9).dropLast()), encoding)
            guard let entries = markup.entries else {
                return encoding == .xml ? "XML.Coder.dictionary(\(value))" : "Form.Dictionary(\(value))"
            }
            let (key, name) = (Name.literal(entries.key), Name.literal(entries.value))
            let tag = Name.literal(entries.name ?? "entry")
            if encoding == .xml {
                for spelled in [entries.name ?? "entry", entries.key, entries.value] { try OpenAPI.Generator.Markup.check(spelled) }
                return "XML.Coder.entries(\(tag), key: \(key), value: \(name), \(value))"
            }
            let under = entries.name == nil ? "" : ", under: \(tag)"
            return "Form.Numbered.entries(Form.Entry(key: \(key), value: \(name), \(value))\(under))"
        }
        let items = shape.items ?? text
        let element = try coder(items, String(type.dropFirst().dropLast()), encoding)
        let item = try schemas.markup(items)
        let name = item.name ?? markup.name ?? "member"
        if encoding == .xml { return "XML.Coder.list(\(try item.tag(name)), \(element))" }
        return "Form.Numbered(\(element)\(markup.isWrapped ? ", under: \(Name.literal(name))" : ""))"
    }

    private mutating func member(_ key: String, _ schema: JSON_Schema, _ type: String) throws(OpenAPI.Error) -> String {
        let markup = try schemas.markup(schema)
        if markup.isText { return "XML.Member(text: \(try coder(schema, type, .xml)))" }
        let name = markup.name ?? key
        if let outer = markup.surrounding { return "XML.Member(\(try markup.tag(name)), \(try coder(schema, type, .xml)), within: \(outer))" }
        if markup.isAttribute { return "XML.Member(attribute: \(try markup.tag(name)), \(try coder(schema, type, .xml)))" }
        guard type.hasPrefix("[") else { return "XML.Member(\(try markup.tag(name)), \(try coder(schema, type, .xml)))" }
        let shape = try schemas.shape(schemas.present(schema))
        if type.hasPrefix("[String: ") {
            guard let entries = markup.entries, entries.name == nil, let value = shape.additional else {
                return "XML.Member(\(try markup.tag(name)), \(try coder(schema, type, .xml)))"
            }
            let tag = try markup.tag(name)
            for spelled in [entries.key, entries.value] { try OpenAPI.Generator.Markup.check(spelled) }
            let coder = try coder(value, String(type.dropFirst(9).dropLast()), .xml)
            return "XML.Member(entries: \(tag), key: \(Name.literal(entries.key)), value: \(Name.literal(entries.value)), \(coder))"
        }
        let items = shape.items ?? .object(JSON_Schema.Object())
        let item = try schemas.markup(items)
        let element = try coder(items, String(type.dropFirst().dropLast()), .xml)
        var each: String?
        if let stated = item.name { each = try item.tag(stated) }
        if markup.isWrapped {
            let tag = try markup.tag(name)
            let listed = if let each { each } else { try OpenAPI.Generator.Markup.named(name) }
            return "XML.Member(\(tag), XML.Coder.list(\(listed), \(element)))"
        }
        if let each { return "XML.Member(each: \(each), \(element))" }
        return "XML.Member(each: \(try markup.tag(name)), \(element))"
    }

    private mutating func elements(of shape: Shape) throws(OpenAPI.Error) -> [String] {
        var names: [String] = []
        for (key, schema) in shape.properties {
            let markup = try schemas.markup(schema)
            guard !markup.isAttribute, !markup.isText else { continue }
            var name = markup.name ?? key
            if !markup.isWrapped, let items = try schemas.shape(schemas.present(schema)).items, let each = try schemas.markup(items).name { name = each }
            names.append(name)
        }
        return names
    }

    mutating func coding(_ fields: [Field], of shape: Shape, _ encoding: Encoding) throws(OpenAPI.Error) -> String {
        var arguments: [String] = []
        var statements: [String: String] = [:]
        for field in fields {
            guard !field.isRest, let schema = shape.properties[field.key] else { continue }
            let label = Name.escaped(field.name)
            let isOptional = field.optional || field.constant != nil && !shape.required.contains(field.key)
            let member: String
            var read: String
            if encoding == .xml {
                member = try self.member(field.key, schema, field.type)
                read = "try \(member).\(isOptional ? "optional" : "required")(in: xml)"
                statements[field.key] = "try \(member).write(value.\(label), into: &xml)"
            } else {
                let coder = try coder(schema, field.type, encoding)
                let key = Name.literal(try schemas.markup(schema).name ?? field.key)
                member = "Form.Member(\(key), \(isOptional ? "Form.Optional(\(coder))" : coder))"
                read = "try \(member).read(from: node)"
                statements[field.key] = "try \(member).write(value.\(label), into: &members)"
            }
            if let constant = field.constant, isOptional { read = "(\(read)) ?? .\(constant)" }
            arguments.append("\(Name.argument(label)): \(read)")
        }
        var writes = shape.properties.names.compactMap { statements[$0] }
        if encoding == .xml, let value = shape.additional, let rest = fields.first(where: \.isRest) {
            let stated = try elements(of: shape)
            let besides = stated.isEmpty ? "" : ", besides: [\(stated.map(Name.literal).joined(separator: ", "))]"
            let coder = "XML.Coder.dictionary(\(try coder(value, String(rest.type.dropFirst(9).dropLast()), .xml))\(besides))"
            let label = Name.escaped(rest.name)
            arguments.append("\(Name.argument(label)): try \(coder).read(xml)")
            writes.append("try \(coder).write(value.\(label), &xml)")
        }
        let space = "                "
        let made = arguments.isEmpty ? "Self()" : "Self(\n\(arguments.map { "\(space)    \($0)" }.joined(separator: ",\n"))\n\(space))"
        let written = writes.map { "\(space)\($0)\n" }.joined()
        let (node, value) = (arguments.isEmpty ? "_" : encoding == .xml ? "xml" : "node", arguments.isEmpty ? "_" : "value")
        let silence = fields.contains { $0.deprecation != nil } ? "    \(Self.silence)\n" : ""
        guard encoding == .xml else {
            var text = silence + "    public static var fields: \(self.space).Choices<Self> {\n        .init(\n"
            text += "            read: { (\(node): Form.Node) throws(Form.Error) in\n\(space)\(made)\n            },\n"
            text += "            write: { (\(value): Self, node: inout Form.Node) throws(Form.Error) in\n"
            text += "\(space)\(writes.isEmpty ? "let" : "var") members: [Form.Node.Member] = []\n\(written)"
            return text + "\(space)node = Form.Node(record: members)\n            }\n        )\n    }\n"
        }
        var text = silence + "    public static var markup: XML.Coder<Self> {\n        .init(\n"
        text += "            read: { (\(node): XML) throws(XML.Error) in\n\(space)\(made)\n            },\n"
        text += "            write: { (\(value): Self, \(node): inout XML) throws(XML.Error) in\n\(written)"
        return text + "            }\n        )\n    }\n"
    }

    mutating func markup(_ members: [Member]) throws(OpenAPI.Error) -> String {
        var reads = ""
        var writes = ""
        let space = "                "
        for member in Member.ranked(members) {
            let label = Name.escaped(member.name)
            if let tag = member.tag {
                let coder = try self.member(tag, member.schema, member.type)
                reads += "\(space)if let value = try \(coder).optional(in: xml) { return .\(label)(value) }\n"
                writes += "\(space)case .\(label)(let value): try \(coder).write(value, into: &xml)\n"
            } else {
                let coder = try coder(member.schema, member.type, .xml)
                reads += "\(space)do throws(XML.Error) { return .\(label)(try \(coder).read(xml)) } catch {}\n"
                writes += "\(space)case .\(label)(let value): try \(coder).write(value, &xml)\n"
            }
        }
        var text = "    public static var markup: XML.Coder<Self> {\n        .init(\n"
        text += "            read: { (xml: XML) throws(XML.Error) in\n\(reads)\(space)return .other(xml)\n            },\n"
        text += "            write: { (value: Self, xml: inout XML) throws(XML.Error) in\n\(space)switch value {\n\(writes)"
        text += "\(space)case .other(let value): try XML.markup.write(value, &xml)\n\(space)}\n"
        return text + "            }\n        )\n    }\n"
    }
}
