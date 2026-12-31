#if Interface
    public import GraphQL
    import JSON

    extension GraphQL {

        public struct Fields<Object> {

            public init() {}
        }
    }

    extension GraphQL.Fields {

        public var __typename: GraphQL.Choice<Object, String> { GraphQL.Choice("__typename") }
    }

    extension GraphQL.Fields: Swift.Sendable where Object: Swift.Sendable {}
    extension GraphQL.Fields: Swift.Equatable where Object: Swift.Equatable {}
    extension GraphQL.Fields: Swift.Hashable where Object: Swift.Hashable {}
#endif
