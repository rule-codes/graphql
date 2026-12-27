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
#endif
