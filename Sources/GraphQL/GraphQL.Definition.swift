extension GraphQL {

    public indirect enum Definition: Sendable, Hashable {

        case operation(GraphQL.Operation)

        case fragment(GraphQL.Fragment)

        case root(Root)

        case type(Named)

        case directive(Directive)

        case extending(Definition)
    }
}
