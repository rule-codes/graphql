import Product_Macro

extension GraphQL.Definition {

    @Memberwise
    public struct Case: Sendable, Hashable {

        public var description: String?

        public var name: String

        public var directives: [GraphQL.Directive] = []
    }
}
