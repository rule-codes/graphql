extension GraphQL.Document.Error {

    public enum Reason: Sendable, Hashable {

        case character

        case number

        case string

        case escape

        case expected(String, found: String)

        case nested(limit: Int)
    }
}

extension GraphQL.Document.Error.Reason: CustomStringConvertible {

    public var description: String {
        switch self {
        case .character: "a character that begins no token"
        case .number: "a number that GraphQL does not write so"
        case .string: "a string without its end"
        case .escape: "an escape that stands for no character"
        case .expected(let expected, let found): "expected \(expected), found \(found)"
        case .nested(let limit): "nested deeper than \(limit)"
        }
    }
}
