import GraphQL
import Testing

@Suite struct `GraphQL.Schema Tests` {}

extension `GraphQL.Schema Tests` {

    static func schema(_ text: String) throws -> GraphQL.Schema { try GraphQL.Schema(try GraphQL.Document(text)) }
}

extension `GraphQL.Schema Tests` {

    @Test
    func `an extension is part of the type it extends, wherever it stands`() throws {
        let schema = try Self.schema(
            """
            extend type Query { b: Int @late }
            type Query { a: Color }
            extend enum Color { BLUE }
            enum Color { RED }
            extend type Query @whole
            """
        )
        #expect(schema.root(.query)?.fields.map(\.name) == ["a", "b"])
        #expect(schema["Query"]?.directives.map(\.name) == ["whole"])
        #expect(schema["Color"]?.kind == .enumeration([.init(name: "RED"), .init(name: "BLUE")]))
        #expect(schema.root(.mutation) == nil)
    }

    @Test
    func `the roots are those the schema states, and else those of the usual names`() throws {
        #expect(try Self.schema("schema { query: A } type A { a: Int } type Mutation { b: Int }").root(.mutation) == nil)
        #expect(try Self.schema("type Query { a: Int } type Mutation { b: Int }").root(.mutation)?.name == "Mutation")
    }

    @Test
    func `the possible types of an interface and of a union are its objects`() throws {
        let schema = try Self.schema(
            "type Query { a: N u: U } interface N { a: Int } interface M implements N { a: Int } type X implements M & N { a: Int } type Y { b: Int } union U = X | Y"
        )
        #expect(schema["N"].map { schema.possible($0).map(\.name) } == ["X"])
        #expect(schema["U"].map { schema.possible($0).map(\.name) } == ["X", "Y"])
    }

    @Test(arguments: [
        ("type A { a: B }", GraphQL.Schema.Error.unfit("B", at: "A.a")),
        ("type A { a: B } input B { c: Int }", .unfit("B", at: "A.a")),
        ("type A { a(b: A): Int }", .unfit("A", at: "A.a.b")),
        ("type A { a: Int a: Int }", .repeated("A.a")),
        ("type A { a: Int } scalar A", .repeated("A")),
        ("extend type A { a: Int }", .unknown("A")),
        ("scalar A extend type A { a: Int }", .unknown("A")),
        ("union U = Int", .unfit("Int", at: "U")),
        ("schema { query: Int }", .unfit("Int", at: "schema.query")),
        ("{ a }", .executable),
    ])
    func `a schema that contradicts itself is refused`(text: String, error: GraphQL.Schema.Error) throws {
        let document = try GraphQL.Document(text)
        #expect(throws: error) { try GraphQL.Schema(document) }
    }
}
