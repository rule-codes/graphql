import Product_Macro

extension GraphQL.Definition {

    @Memberwise
    public struct Field: Sendable, Hashable {

        public var description: String?

        public var name: String

        public var arguments: [Input] = []

        public var type: GraphQL.Reference

        public var directives: [GraphQL.Directive] = []
    }
}
