extension GraphQL {

    public indirect enum Selection: Sendable, Hashable {

        case field(Field)

        case spread(Spread)

        case inline(Inline)
    }
}
