extension GraphQL {

    public indirect enum Value: Sendable, Hashable {

        case variable(String)

        case integer(String)

        case float(String)

        case string(String)

        case boolean(Bool)

        case null

        case name(String)

        case list([GraphQL.Value])

        case object([GraphQL.Argument])
    }
}

extension GraphQL.Value {

    public var text: String? {
        guard case .string(let text) = self else { return nil }
        return text
    }
}
