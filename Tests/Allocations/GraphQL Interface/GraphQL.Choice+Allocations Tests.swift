#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import GraphQL_Interface
    import Testing

    extension Allocations {
        private enum Shop {}
        private enum Product {}

        @Test
        func `A choice of a field, of an object's fields and of a type`() {
            let nested = GraphQL.Choice<Product, String>("name")
            Self.record("GraphQL.Choice.init(_:_:)", expected: 0) { Benchmark.consume(GraphQL.Choice<Product, String>("name")) }
            // CEILING: The list of what is chosen within, and what reads it.
            Self.record("GraphQL.Choice.init(_:_:choosing:as:)", expected: 2) {
                Benchmark.consume(GraphQL.Choice<Shop, String?>("product", choosing: nested) { $0.optional })
            }
            // CEILING: The list of what is chosen within, and what reads it.
            Self.record("GraphQL.Choice.init(on:_:)", expected: 2) { Benchmark.consume(GraphQL.Choice<Shop, String?>(on: "Product", nested)) }
            // CEILING: What the caller's function and the choice it changes are held in.
            Self.record("GraphQL.Choice.map(_:)", expected: 1) { Benchmark.consume(nested.map(\.count)) }
            // CEILING: The type, and the value, held until the request is written.
            Self.record("GraphQL.Parameter.init(_:_:_:)", expected: 2) { Benchmark.consume(GraphQL.Parameter("id", .named("ID"), "7")) }
        }
    }
#endif
