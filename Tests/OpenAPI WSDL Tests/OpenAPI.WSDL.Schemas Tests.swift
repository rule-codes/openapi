#if WSDL
    import Byte
    import IETF_RFC_3987
    import IETF_RFC_8259
    import OpenAPI
    import OpenAPI_WSDL
    import Testing
    import W3C_WSDL
    import W3C_XML_Schema_2

    @Suite
    struct `OpenAPI.WSDL.Schemas Tests` {}

    extension `OpenAPI.WSDL.Schemas Tests` {

        private static func expect(
            _ types: String,
            _ form: String = #"elementFormDefault="qualified""#,
            are expected: String,
            _ location: SourceLocation = #_sourceLocation
        ) throws {
            #expect(try `OpenAPI.WSDL Tests`.schemas(types, form) == (try `OpenAPI.WSDL Tests`.json(expected)), sourceLocation: location)
        }

        private static func sequence(_ elements: String) -> String {
            #"<x:complexType name="A"><x:sequence>\#(elements)</x:sequence></x:complexType>"#
        }

        private static let datatypes: [(datatype: String, schema: String)] = [
            ("anyType", "{}"), ("anySimpleType", #"{"type": "string"}"#), ("boolean", #"{"type": "boolean"}"#),
            ("decimal", #"{"type": "string", "format": "decimal"}"#), ("float", #"{"type": "number"}"#), ("double", #"{"type": "number"}"#),
            ("dateTime", #"{"type": "string", "format": "date-time"}"#), ("date", #"{"type": "string", "format": "date"}"#),
            ("time", #"{"type": "string", "format": "time"}"#), ("base64Binary", #"{"type": "string", "format": "byte"}"#),
            ("anyURI", #"{"type": "string", "format": "uri"}"#), ("integer", #"{"type": "integer", "format": "int64"}"#),
            ("short", #"{"type": "integer", "format": "int32"}"#), ("unsignedLong", #"{"type": "integer", "format": "uint64"}"#),
            ("unsignedByte", #"{"type": "integer", "format": "uint32"}"#), ("duration", #"{"type": "string"}"#),
        ]

        @Test(arguments: Self.datatypes)
        func `a datatype of XML Schema has one type and format`(datatype: String, schema: String) throws {
            try Self.expect(
                Self.sequence(#"<x:element name="C" type="x:\#(datatype)"/>"#),
                are: #"{"A": {"type": "object", "properties": {"C": \#(schema)}, "required": ["C"]}}"#
            )
        }

        @Test
        func `a type written where it is used stands there, and a list or a union is text`() throws {
            try Self.expect(
                Self.sequence(
                    """
                    <x:element name="L"><x:simpleType><x:list itemType="x:int"/></x:simpleType></x:element>
                    <x:element name="U"><x:simpleType><x:union memberTypes="x:int x:string"/></x:simpleType></x:element>
                    <x:element name="R"><x:simpleType><x:restriction><x:simpleType><x:restriction base="x:token"/></x:simpleType><x:enumeration value="a"/></x:restriction></x:simpleType></x:element>
                    <x:element name="N"><x:complexType><x:sequence><x:element name="M" type="x:int"/></x:sequence></x:complexType></x:element>
                    <x:element name="W"/>
                    """
                ),
                are: """
                    {"A": {"type": "object", "properties": {"L": {"type": "string"}, "U": {"type": "string"}, "R": {"type": "string", "enum": ["a"]},
                      "N": {"type": "object", "properties": {"M": {"type": "integer", "format": "int32"}}, "required": ["M"]}, "W": {}},
                      "required": ["L", "U", "R", "N", "W"]}}
                    """
            )
        }

        private static let undeclared: [(types: String, local: String)] = [
            (sequence(#"<x:element name="C" type="t:None"/>"#), "None"),
            (sequence(#"<x:element ref="t:None"/>"#), "None"),
            (sequence(#"<x:group ref="t:None"/>"#), "None"),
            (sequence(#"<x:group ref="t:G"/>"#) + #"<x:group name="G"><x:sequence><x:group ref="t:G"/></x:sequence></x:group>"#, "G"),
            (sequence(#"<x:element name="C" type="t:S"/>"#) + #"<x:simpleType name="S"><x:restriction base="t:None"/></x:simpleType>"#, "None"),
            (sequence(#"<x:element name="C" type="t:S"/>"#) + #"<x:simpleType name="S"><x:restriction base="t:S"/></x:simpleType>"#, "S"),
            (#"<x:complexType name="A"><x:attribute ref="t:None"/></x:complexType>"#, "None"),
            (#"<x:complexType name="A"><x:attributeGroup ref="t:None"/></x:complexType>"#, "None"),
            (
                #"<x:complexType name="A"><x:attributeGroup ref="t:M"/></x:complexType><x:attributeGroup name="M"><x:attributeGroup ref="t:M"/></x:attributeGroup>"#,
                "M"
            ),
            (#"<x:complexType name="A"><x:complexContent><x:extension base="t:None"/></x:complexContent></x:complexType>"#, "None"),
            (#"<x:complexType name="A"><x:complexContent><x:restriction base="t:None"/></x:complexContent></x:complexType>"#, "None"),
            (#"<x:complexType name="A"><x:complexContent><x:restriction base="t:A"/></x:complexContent></x:complexType>"#, "A"),
            (#"<x:complexType name="A"><x:simpleContent><x:extension base="t:None"/></x:simpleContent></x:complexType>"#, "None"),
        ]

        @Test(arguments: Self.undeclared)
        func `a name that no document declares, or that is stated by itself, is refused`(types: String, local: String) throws {
            let error = OpenAPI.WSDL.Error.unresolved(.init(namespace: try .init("urn:t"), local: local))
            #expect(throws: error) { try `OpenAPI.WSDL Tests`.schemas(types) }
        }

        @Test
        func `what has one name in two namespaces, or as a type and an element, gets a name of its own`() throws {
            let other = """
                </x:schema><x:schema targetNamespace="urn:u" xmlns:u="urn:u"><x:complexType name="A"><x:sequence><x:element name="D" type="x:int"/></x:sequence></x:complexType>
                <x:element name="A"><x:complexType><x:sequence><x:element name="E" type="x:boolean"/></x:sequence></x:complexType></x:element></x:schema>
                <x:schema><x:simpleType name="Z"><x:restriction base="x:int"/></x:simpleType></x:schema>
                <x:schema targetNamespace="urn:t"><x:element name="F" type="x:date"/>
                """
            let types = Self.sequence(#"<x:element name="C" type="u:A" xmlns:u="urn:u"/><x:element ref="u:A" xmlns:u="urn:u"/><x:element ref="t:F"/>"#) + other
            try Self.expect(
                types,
                are: """
                    {"A": {"type": "object", "properties": {
                        "C": {"$ref": "#/components/schemas/A2", "xml": {"prefix": "n1", "namespace": "urn:t"}},
                        "A": {"$ref": "#/components/schemas/AElement", "xml": {"prefix": "n2", "namespace": "urn:u"}},
                        "F": {"type": "string", "format": "date", "xml": {"prefix": "n1", "namespace": "urn:t"}}}, "required": ["C", "A", "F"]},
                     "AElement": {"type": "object", "properties": {"E": {"type": "boolean"}}, "required": ["E"]},
                     "A2": {"type": "object", "properties": {"D": {"type": "integer", "format": "int32"}}, "required": ["D"]}}
                    """
            )
        }

        @Test
        func `elements stand below prefixes as soon as one of them has no namespace, however deep`() throws {
            let prefixed = #"{"type": "integer", "format": "int32", "xml": {"prefix": "n1", "namespace": "urn:t"}}"#
            let used = Self.sequence(#"<x:element name="C" type="x:int"/>"#)
            for hidden in [
                #"<x:element name="Z"><x:complexType><x:sequence><x:element name="D" form="unqualified"/></x:sequence></x:complexType></x:element>"#,
                #"<x:group name="Z"><x:sequence><x:element name="D" form="unqualified"/></x:sequence></x:group>"#,
                #"<x:complexType name="Z"><x:complexContent><x:extension base="t:A"><x:sequence><x:element name="D" form="unqualified"/></x:sequence></x:extension></x:complexContent></x:complexType>"#,
                #"<x:complexType name="Z"><x:sequence><x:element name="E"><x:complexType><x:sequence><x:element name="D" form="unqualified"/></x:sequence></x:complexType></x:element></x:sequence></x:complexType>"#,
            ] {
                try Self.expect(used + hidden, are: #"{"A": {"type": "object", "properties": {"C": \#(prefixed)}, "required": ["C"]}}"#)
            }
            let plain = """
                <x:group name="Z"/><x:complexType name="Y"/><x:complexType name="X"><x:complexContent><x:extension base="t:A"/></x:complexContent></x:complexType>
                <x:complexType name="W"><x:simpleContent><x:extension base="x:int"/></x:simpleContent></x:complexType><x:element name="V"><x:complexType/></x:element>
                """
            try Self.expect(used + plain, are: #"{"A": {"type": "object", "properties": {"C": {"type": "integer", "format": "int32"}}, "required": ["C"]}}"#)
        }

        @Test
        func `an attribute has the namespace its form gives it, the language is that of XML, and a forbidden one is left out`() throws {
            try Self.expect(
                """
                <x:complexType name="A"><x:attribute name="q" form="qualified"/><x:attribute ref="xml:lang"/><x:attribute ref="t:unit" use="prohibited"/>
                <x:attribute name="s"><x:simpleType><x:restriction base="x:byte"/></x:simpleType></x:attribute><x:attribute name="any" type="x:anyType" use="required"/></x:complexType>
                <x:attribute name="unit" type="x:string"/>
                """,
                are: """
                    {"A": {"type": "object", "properties": {"q": {"type": "string", "xml": {"attribute": true, "prefix": "n1", "namespace": "urn:t"}},
                      "lang": {"type": "string", "xml": {"attribute": true, "prefix": "xml"}},
                      "s": {"type": "integer", "format": "int32", "xml": {"attribute": true}}, "any": {"xml": {"attribute": true}}}, "required": ["any"]}}
                    """
            )
            try Self.expect(
                #"<x:complexType name="A"><x:attribute ref="xml:lang" use="required"/></x:complexType>"#,
                are: #"{"A": {"type": "object", "properties": {"lang": {"type": "string", "xml": {"attribute": true, "prefix": "xml"}}}, "required": ["lang"]}}"#
            )
        }

        @Test
        func `text that extends a type with text holds that type, and the names of a group do not take its own`() throws {
            try Self.expect(
                """
                <x:complexType name="A"><x:simpleContent><x:extension base="t:B"><x:attribute name="unit"/></x:extension></x:simpleContent></x:complexType>
                <x:complexType name="B"><x:simpleContent><x:extension base="x:int"><x:attributeGroup ref="t:M"/></x:extension></x:simpleContent></x:complexType>
                <x:attributeGroup name="M"><x:attribute name="m"/></x:attributeGroup>
                """,
                are: """
                    {"A": {"allOf": [{"$ref": "#/components/schemas/B"}, {"type": "object", "properties": {"unit": {"type": "string", "xml": {"attribute": true}}}}]},
                     "B": {"type": "object", "properties": {"value": {"type": "integer", "format": "int32", "xml": {"nodeType": "text"}},
                       "m": {"type": "string", "xml": {"attribute": true}}}, "required": ["value"]}}
                    """
            )
        }

        @Test
        func `an extension that adds nothing is its base alone`() throws {
            try Self.expect(
                #"<x:complexType name="A"><x:complexContent><x:extension base="t:B"/></x:complexContent></x:complexType><x:complexType name="B"/>"#,
                are: ##"{"A": {"allOf": [{"$ref": "#/components/schemas/B"}]}, "B": {"type": "object", "additionalProperties": false}}"##
            )
        }

        @Test
        func `a restriction holds the attributes of every type above it`() throws {
            try Self.expect(
                """
                <x:complexType name="A"><x:complexContent><x:restriction base="t:B"/></x:complexContent></x:complexType>
                <x:complexType name="B"><x:complexContent><x:extension base="t:C"><x:attribute name="b"/></x:extension></x:complexContent></x:complexType>
                <x:complexType name="C"><x:complexContent><x:restriction base="x:anyType"><x:attribute name="c" use="required"/></x:restriction></x:complexContent></x:complexType>
                """,
                are: """
                    {"A": {"type": "object", "properties": {"b": {"type": "string", "xml": {"attribute": true}}, "c": {"type": "string", "xml": {"attribute": true}}},
                      "required": ["c"]}}
                    """
            )
        }

        @Test
        func `an element that stands twice is a list, one that may stand no time is absent, and a group may hold nothing`() throws {
            try Self.expect(
                Self.sequence(
                    """
                    <x:element name="C" type="x:int" minOccurs="0"/><x:element name="D" type="x:int" maxOccurs="0"/><x:element name="C" type="x:int"/>
                    <x:element name="E" type="x:int" maxOccurs="2"/><x:element name="E" type="x:int" minOccurs="0"/><x:group ref="t:G"/>
                    """
                ) + #"<x:group name="G"/>"#,
                are: """
                    {"A": {"type": "object", "properties": {"C": {"type": "array", "items": {"type": "integer", "format": "int32"}},
                      "E": {"type": "array", "items": {"type": "integer", "format": "int32"}}}, "required": ["C", "E"]}}
                    """
            )
        }

        @Test
        func `the name of a repeated element stands with its list`() throws {
            try Self.expect(
                Self.sequence(#"<x:element name="C" type="x:int" form="qualified" maxOccurs="2"/><x:element name="D" type="x:int"/>"#),
                "",
                are: """
                    {"A": {"type": "object", "properties": {"C": {"type": "array", "xml": {"prefix": "n1", "namespace": "urn:t"},
                      "items": {"type": "integer", "format": "int32"}}, "D": {"type": "integer", "format": "int32"}}, "required": ["C", "D"]}}
                    """
            )
        }

        @Test
        func `an attribute that shares its name with an element and with another attribute is written once more`() throws {
            try Self.expect(
                """
                <x:complexType name="A"><x:sequence><x:element name="c" type="x:int"/></x:sequence><x:attribute name="c"/><x:attribute ref="t:c"/></x:complexType>
                <x:attribute name="c" type="x:string"/>
                """,
                are: """
                    {"A": {"type": "object", "properties": {"c": {"type": "integer", "format": "int32"},
                      "cAttribute": {"type": "string", "xml": {"attribute": true, "name": "c"}}}, "required": ["c"]}}
                    """
            )
        }

        @Test
        func `an element named by reference may be absent where it is nil or optional, and what stands in for it is named as not read`() throws {
            let types = """
                <x:element name="Ask" type="t:A"/>\(`OpenAPI.WSDL Tests`.told)<x:complexType name="A"><x:sequence>
                <x:element ref="t:N"/><x:element ref="t:O"/><x:element ref="t:O2" minOccurs="0"/><x:group ref="t:G" minOccurs="0"/><x:group ref="t:H" maxOccurs="2"/>
                </x:sequence></x:complexType>
                <x:element name="N" type="x:int" nillable="true" abstract="true"/><x:element name="O" type="x:int"/><x:element name="O2" type="x:int"/>
                <x:group name="G"><x:sequence><x:element ref="t:P"/></x:sequence></x:group><x:element name="P" type="x:int"/>
                <x:group name="H"><x:sequence><x:element ref="t:Q"/></x:sequence></x:group><x:element name="Q" type="x:int"/>
                """
            let read = try `OpenAPI.WSDL Tests`.read(`OpenAPI.WSDL Tests`.document(schema: types))
            #expect(read.unread == [.init("N", .abstract)])
            let whole = #"{"type": "integer", "format": "int32"}"#
            #expect(
                read.value["components"]?["schemas"]
                    == (try `OpenAPI.WSDL Tests`.json(
                        """
                        {"A": {"type": "object", "properties": {"N": \(whole), "O": \(whole), "O2": \(whole), "P": \(whole), "Q": {"type": "array", "items": \(whole)}},
                          "required": ["O", "Q"]}}
                        """
                    ))
            )
        }
    }
#endif
