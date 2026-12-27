import Product_Macro

extension GraphQL.Selection {

    @Memberwise
    public struct Inline: Sendable, Hashable {

        public var type: String?

        public var directives: [GraphQL.Directive] = []

        public var selections: [GraphQL.Selection]
    }
}
