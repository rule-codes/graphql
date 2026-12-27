import Product_Macro

extension GraphQL {

    @Memberwise
    public struct Variable: Sendable, Hashable {

        public var description: String?

        public var name: String

        public var type: GraphQL.Reference

        public var initial: GraphQL.Value?

        public var directives: [GraphQL.Directive] = []
    }
}
