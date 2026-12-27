import Product_Macro

extension GraphQL.Definition {

    @Memberwise
    public struct Input: Sendable, Hashable {

        public var description: String?

        public var name: String

        public var type: GraphQL.Reference

        public var initial: GraphQL.Value?

        public var directives: [GraphQL.Directive] = []
    }
}

extension GraphQL.Definition.Input {

    public var isRequired: Bool { type.isRequired && initial == nil }
}
