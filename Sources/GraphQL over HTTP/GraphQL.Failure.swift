#if Interface
    public import GraphQL

    extension GraphQL {

        public struct Failure: Swift.Error, Hashable {

            public var errors: [GraphQL.Error]

            public init(_ errors: [GraphQL.Error]) {
                self.errors = errors
            }
        }
    }

    extension GraphQL.Failure: CustomStringConvertible {

        public var description: String { errors.map(\.description).joined(separator: "\n") }
    }
#endif
