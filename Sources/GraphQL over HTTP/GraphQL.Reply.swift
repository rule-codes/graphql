#if Interface
    public import GraphQL
    public import JSON

    extension GraphQL {

        public struct Reply<Value> {

            public var data: Value?

            public var errors: [GraphQL.Error]

            public var extensions: JSON?

            public init(data: Value?, errors: [GraphQL.Error] = [], extensions: JSON? = nil) {
                self.data = data
                self.errors = errors
                self.extensions = extensions
            }
        }
    }

    extension GraphQL.Reply: Sendable where Value: Sendable {}
    extension GraphQL.Reply: Equatable where Value: Equatable {}
    extension GraphQL.Reply: Hashable where Value: Hashable {}

    extension GraphQL.Reply {

        public init(_ json: JSON, reading: (JSON) throws(JSON.Error) -> Value) throws(JSON.Error) {
            let errors = json["errors"]
            guard json.isObject, !json["data"].isNull || !errors.isNull else { throw .missingKey("data") }
            self.init(
                data: json["data"].isNull ? nil : try reading(json["data"]),
                errors: errors.isNull ? [] : try GraphQL.Error.all(in: errors),
                extensions: json["extensions"].isNull ? nil : json["extensions"]
            )
        }

        public func get() throws(GraphQL.Failure) -> Value {
            guard errors.isEmpty, let data else { throw GraphQL.Failure(errors) }
            return data
        }
    }
#endif
