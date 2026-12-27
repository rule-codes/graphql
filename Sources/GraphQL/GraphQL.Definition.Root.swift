import Product_Macro

extension GraphQL.Definition {

    @Memberwise
    public struct Root: Sendable, Hashable {

        public var description: String?

        public var directives: [GraphQL.Directive] = []

        public var operations: [Entry] = []
    }
}
