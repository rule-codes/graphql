#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import GraphQL_over_HTTP
    import Testing

    extension Allocations {
        @Test
        func `An error written as JSON`() {
            let error = GraphQL.Error(message: "late")
            // CEILING: The members of the object.
            Self.record("GraphQL.Error.json", expected: 1) { Benchmark.consume(error.json) }
        }
    }
#endif
