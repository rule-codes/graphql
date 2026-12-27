extension GraphQL.Definition.Named {

    public enum Kind: Sendable, Hashable {

        case scalar

        case object(Composite)

        case interface(Composite)

        case union([String])

        case enumeration([GraphQL.Definition.Case])

        case input([GraphQL.Definition.Input])
    }
}
