#if WSDL
    import OpenAPI
    import W3C_XML_Schema_1

    extension OpenAPI.WSDL.Index {

        struct Held<Component> {

            let component: Component

            let schema: W3C.XML.Schema.`1`.Schema

            init(_ component: Component, in schema: W3C.XML.Schema.`1`.Schema) {
                self.component = component
                self.schema = schema
            }
        }
    }
#endif
