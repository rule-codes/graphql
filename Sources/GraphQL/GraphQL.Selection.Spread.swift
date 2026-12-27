import Product_Macro

extension GraphQL.Selection {

    @Memberwise
    public struct Spread: Sendable, Hashable {

        public var fragment: String

        public var directives: [GraphQL.Directive] = []
    }
}
