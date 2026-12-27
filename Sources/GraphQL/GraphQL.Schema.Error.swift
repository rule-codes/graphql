extension GraphQL.Schema {

    public enum Error: Swift.Error, Hashable {

        case executable

        case repeated(String)

        case unknown(String)

        case unfit(String, at: String)
    }
}

extension GraphQL.Schema.Error: CustomStringConvertible {

    public var description: String {
        switch self {
        case .executable: "a schema holds no operation and no fragment"
        case .repeated(let name): "\(name) is defined twice"
        case .unknown(let name): "\(name) is extended and not defined, or defined as another kind"
        case .unfit(let name, let place): "\(place): \(name) is not defined, or is of a kind that cannot stand here"
        }
    }
}
