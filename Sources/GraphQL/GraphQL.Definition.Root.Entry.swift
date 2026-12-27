extension GraphQL.Definition.Root {

    public struct Entry: Sendable, Hashable {

        public var kind: GraphQL.Operation.Kind

        public var type: String

        public init(_ kind: GraphQL.Operation.Kind, _ type: String) {
            self.kind = kind
            self.type = type
        }
    }
}
