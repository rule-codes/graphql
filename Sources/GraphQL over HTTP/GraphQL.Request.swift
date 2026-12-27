#if Interface
    public import GraphQL
    public import JSON

    extension GraphQL {

        public struct Request: Hashable {

            public var query: String

            public var operationName: String?

            public var variables: [String: JSON]

            public init(query: String, operationName: String? = nil, variables: [String: JSON] = [:]) {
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
            if !variables.isEmpty {
                members.append(("variables", .object(variables.sorted { $0.key < $1.key }.map { ($0.key, $0.value) })))
            }
            return .object(members)
        }
    }
#endif
