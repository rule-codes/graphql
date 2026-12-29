#if Interface
    public import GraphQL
    import JSON

    extension GraphQL {

        @resultBuilder
        public enum Builder<Object> {}
    }

    extension GraphQL.Builder {

        public static func buildBlock<Value>(_ choice: GraphQL.Choice<Object, Value>) -> GraphQL.Choice<Object, Value> { choice }

        public static func buildBlock<First, Second, each Rest>(
            _ first: GraphQL.Choice<Object, First>,
            _ second: GraphQL.Choice<Object, Second>,
            _ rest: repeat GraphQL.Choice<Object, each Rest>
        ) -> GraphQL.Choice<Object, (First, Second, repeat each Rest)> {
            var nodes = first.nodes.list + second.nodes.list
            for choice in repeat each rest { nodes += choice.nodes.list }
            return GraphQL.Choice(.many(nodes)) {
                let (first, second) = (part(first), part(second))
                let others = (repeat part(each rest))
                return { (json: JSON, keys: ArraySlice<String>) throws(JSON.Error) in
                    var keys = keys
                    return (try first(json, &keys), try second(json, &keys), repeat try (each others)(json, &keys))
                }
            }
        }

        private static func part<Value>(_ choice: GraphQL.Choice<Object, Value>) -> (JSON, inout ArraySlice<String>) throws(JSON.Error) -> Value {
            let count = choice.nodes.list.reduce(0) { $0 + $1.count }
            let read = choice.prepared()
            return { (json: JSON, keys: inout ArraySlice<String>) throws(JSON.Error) in
                let own = keys.prefix(count)
                keys = keys.dropFirst(own.count)
                return try read(json, own)
            }
        }
    }
#endif
