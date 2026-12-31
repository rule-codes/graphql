#if Interface
    public import GraphQL
    public import JSON

    extension GraphQL {

        public struct Request: Hashable {

            public var query: String

            public var operationName: String?

            public var variables: JSON?

            public init(query: String, operationName: String? = nil, variables: JSON? = nil) {
                self.query = query
                self.operationName = operationName
                self.variables = variables
            }
        }
    }

    extension GraphQL.Request {

        public var json: JSON {
            var members: [(String, JSON)] = [("query", .string(query))]
            if let operationName { members.append(("operationName", .string(operationName))) }
            if let variables { members.append(("variables", variables)) }
            return .object(members)
        }
    }

    extension GraphQL.Request: Swift.Sendable {}
#endif
