#if WSDL
    import OpenAPI
    import W3C_XML_Schema_2

    extension OpenAPI.WSDL.Schemas {

        enum Component: Hashable {

            case type(W3C.XML.Schema.`2`.QName)

            case element(W3C.XML.Schema.`2`.QName)
        }
    }
#endif
