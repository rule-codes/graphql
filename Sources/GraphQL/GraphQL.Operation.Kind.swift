extension GraphQL.Operation {

    public enum Kind: String, Sendable, Hashable, CaseIterable {

        case query

        case mutation

        case subscription
    }
}
