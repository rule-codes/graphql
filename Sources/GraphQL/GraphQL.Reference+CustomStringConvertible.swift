extension GraphQL.Reference: CustomStringConvertible {

    public var description: String {
        switch self {
        case .named(let name): name
        case .list(let element): "[\(element)]"
        case .required(let type): "\(type)!"
        }
    }
}
