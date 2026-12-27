import Product_Macro

extension GraphQL {

    @Memberwise
    public struct Operation: Sendable, Hashable {

        public var description: String?

        public var kind: Kind = .query

        public var name: String?

        public var variables: [GraphQL.Variable] = []

        public var directives: [GraphQL.Directive] = []

        public var selections: [GraphQL.Selection]
    }
}
