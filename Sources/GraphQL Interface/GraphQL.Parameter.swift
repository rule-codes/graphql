#if Interface
    public import GraphQL
    public import JSON

    extension GraphQL {

        public struct Parameter {

            let name: String

            let type: GraphQL.Reference

            let json: () throws(JSON.Error) -> JSON?

            public init<Value: JSON.Coded>(_ name: String, _ type: GraphQL.Reference, _ value: Value?) {
                self.name = name
                self.type = type
                json = { () throws(JSON.Error) in
                    guard let value else { return nil }
                    return try Value.coder.json(value)
                }
            }
        }
    }
#endif
