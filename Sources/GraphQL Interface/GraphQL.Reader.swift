#if Interface
    public import GraphQL
    public import JSON

    extension GraphQL {

        public struct Reader<Value> {

            @usableFromInline
            let read: (JSON) throws(JSON.Error) -> Value

            init(_ read: @escaping (JSON) throws(JSON.Error) -> Value) {
                self.read = read
            }
        }
    }

    extension GraphQL.Reader {

        public var optional: GraphQL.Reader<Value?> {
            let read = read
            return GraphQL.Reader<Value?> { (json: JSON) throws(JSON.Error) in json.isNull ? nil : try read(json) }
        }

        public var list: GraphQL.Reader<[Value]> {
            let read = read
            return GraphQL.Reader<[Value]> { (json: JSON) throws(JSON.Error) in
                guard let elements = json.array else { throw .typeMismatch(expected: "a list", got: "another value") }
                var values: [Value] = []
                values.reserveCapacity(elements.count)
                for element in elements { values.append(try read(element)) }
                return values
            }
        }
    }
#endif
