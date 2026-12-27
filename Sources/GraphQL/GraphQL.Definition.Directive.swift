import Product_Macro

extension GraphQL.Definition {

    @Memberwise
    public struct Directive: Sendable, Hashable {

        public var description: String?

        public var name: String

        public var arguments: [Input] = []

        public var directives: [GraphQL.Directive] = []

        public var repetition: Repetition = .single

        public var places: [Place]
    }
}
