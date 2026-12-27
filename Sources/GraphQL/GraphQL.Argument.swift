extension GraphQL {

    public struct Argument: Sendable, Hashable {

        public var name: String

        public var value: GraphQL.Value

        public init(_ name: String, _ value: GraphQL.Value) {
            self.name = name
            self.value = value
        }
    }
}
