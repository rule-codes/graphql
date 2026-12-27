import Product_Macro

extension GraphQL.Definition.Named {

    @Memberwise
    public struct Composite: Sendable, Hashable {

        public var interfaces: [String] = []

        public var fields: [GraphQL.Definition.Field] = []
    }
}
