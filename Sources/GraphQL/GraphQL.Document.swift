extension GraphQL {

    public struct Document: Sendable, Hashable {

        public var definitions: [GraphQL.Definition]

        public init(_ definitions: [GraphQL.Definition]) {
            self.definitions = definitions
        }
    }
}

extension GraphQL.Document {

    public init(_ text: String) throws(GraphQL.Document.Error) {
        var parser = GraphQL.Parser(try GraphQL.Token.all(in: text))
        self = try parser.document()
    }
}
