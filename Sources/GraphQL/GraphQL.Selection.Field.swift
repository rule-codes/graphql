import Product_Macro

extension GraphQL.Selection {

    @Memberwise
    public struct Field: Sendable, Hashable {

        public var alias: String?

        public var name: String

        public var arguments: [GraphQL.Argument] = []

        public var directives: [GraphQL.Directive] = []

        public var selections: [GraphQL.Selection]?
    }
}

extension GraphQL.Selection.Field {

    public var key: String { alias ?? name }
}
