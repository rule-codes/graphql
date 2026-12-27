extension GraphQL {

    public struct Directive: Sendable, Hashable {

        public var name: String

        public var arguments: [GraphQL.Argument]

        public init(_ name: String, arguments: [GraphQL.Argument] = []) {
            self.name = name
            self.arguments = arguments
        }
    }
}

extension GraphQL.Directive {

    public subscript(argument: String) -> GraphQL.Value? { arguments.first { $0.name == argument }?.value }
}
