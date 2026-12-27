import GraphQL

extension OpenAPI.Generator.Queries {

    struct Entry {

        let kind: GraphQL.Operation.Kind

        let call: String

        let field: GraphQL.Definition.Field
    }
}
