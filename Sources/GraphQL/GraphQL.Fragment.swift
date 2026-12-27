import Product_Macro

extension GraphQL {

    @Memberwise
    public struct Fragment: Sendable, Hashable {

        public var description: String?

        public var name: String

        public var type: String

        public var directives: [GraphQL.Directive] = []

        public var selections: [GraphQL.Selection]
    }
}
