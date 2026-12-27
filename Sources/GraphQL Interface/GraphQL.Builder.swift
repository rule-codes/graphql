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
            var nodes = first.nodes + second.nodes
            for choice in repeat each rest { nodes += choice.nodes }
            return GraphQL.Choice(nodes) { (json: JSON, keys: ArraySlice<String>) throws(JSON.Error) in
                var keys = keys
                func next<Value>(_ choice: GraphQL.Choice<Object, Value>) throws(JSON.Error) -> Value {
                    let own = keys.prefix(choice.nodes.reduce(0) { $0 + $1.count })
                    keys = keys.dropFirst(own.count)
                    return try choice.read(json, own)
                }
                return (try next(first), try next(second), repeat try next(each rest))
            }
        }
    }
#endif
