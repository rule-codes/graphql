extension GraphQL.Token {

    enum Kind: Hashable {

        case mark(String)

        case name(String)

        case integer(String)

        case float(String)

        case string(String)

        case end
    }
}

extension GraphQL.Token.Kind: CustomStringConvertible {

    var description: String {
        switch self {
        case .mark(let text), .name(let text), .integer(let text), .float(let text): "\"\(text)\""
        case .string: "a string"
        case .end: "the end"
        }
    }
}
