#if WSDL
    import OpenAPI

    extension OpenAPI.WSDL.Index {

        struct Held<Component> {

            let component: Component

            let schema: Int

            init(_ component: Component, in schema: Int) {
                self.component = component
                self.schema = schema
            }
        }
    }
#endif
