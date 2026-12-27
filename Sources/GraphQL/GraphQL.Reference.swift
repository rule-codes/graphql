extension GraphQL {

    public indirect enum Reference: Sendable, Hashable {

        case named(String)

        case list(GraphQL.Reference)

        case required(GraphQL.Reference)
    }
}

extension GraphQL.Reference {

    public var name: String {
        switch self {
        case .named(let name): name
        case .list(let element), .required(let element): element.name
        }
    }

    public var isRequired: Bool {
        guard case .required = self else { return false }
        return true
    }
}
