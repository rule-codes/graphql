#if Interface
    public import GraphQL

    extension GraphQL.Error {

        public enum Step: Sendable, Hashable {

            case field(String)

            case index(Int)
        }
    }

    extension GraphQL.Error.Step: CustomStringConvertible {

        public var description: String {
            switch self {
            case .field(let name): name
            case .index(let index): "\(index)"
            }
        }
    }
#endif
