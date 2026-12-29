#if Interface
    import GraphQL

    extension GraphQL {

        @usableFromInline
        enum Nodes {

            case one(Node)

            case many([Node])
        }
    }

    extension GraphQL.Nodes {

        @usableFromInline
        var list: [GraphQL.Node] {
            switch self {
            case .one(let node): [node]
            case .many(let nodes): nodes
            }
        }
    }
#endif
