import Product_Macro

extension GraphQL.Definition {

    @Memberwise
    public struct Named: Sendable, Hashable {

        public var description: String?

        public var name: String

        public var directives: [GraphQL.Directive] = []

        public var kind: Kind
    }
}
