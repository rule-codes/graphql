#if Interface
    import GraphQL
    import GraphQL_Interface
    import GraphQL_over_HTTP
    import JSON
    import Testing
    import Text

    @Suite struct `GraphQL.Choice Tests` {}

    private enum Query {}
    private enum Product {}
    private enum Maker {}
    private enum Found {}

    extension GraphQL.Fields<Query> {

        fileprivate func product<Value>(
            id: String,
            @GraphQL.Builder<Product> _ choose: (GraphQL.Fields<Product>) -> GraphQL.Choice<Product, Value>
        ) -> GraphQL.Choice<Query, Value?> {
            GraphQL.Choice("product", [.init("id", .required(.named("ID")), id)], choosing: choose(.init())) { $0.optional }
        }

        fileprivate func found<Value>(
            @GraphQL.Builder<Found> _ choose: (GraphQL.Fields<Found>) -> GraphQL.Choice<Found, Value>
        ) -> GraphQL.Choice<Query, [Value?]> {
            GraphQL.Choice("found", choosing: choose(.init())) { $0.optional.list }
        }
    }

    extension GraphQL.Fields<Product> {

        fileprivate var name: GraphQL.Choice<Product, String> { .init("name") }

        fileprivate var tags: GraphQL.Choice<Product, [String?]?> { .init("tags") }

        fileprivate func image(size: Int? = nil) -> GraphQL.Choice<Product, String?> { .init("image", [.init("size", .named("Int"), size)]) }

        fileprivate func maker<Value>(
            @GraphQL.Builder<Maker> _ choose: (GraphQL.Fields<Maker>) -> GraphQL.Choice<Maker, Value>
        ) -> GraphQL.Choice<Product, Value> {
            .init("maker", choosing: choose(.init())) { $0 }
        }
    }

    extension GraphQL.Fields<Maker> {

        fileprivate var name: GraphQL.Choice<Maker, String> { .init("name") }
    }

    extension GraphQL.Fields<Found> {

        fileprivate func on<Value>(
            _: Product.Type,
            @GraphQL.Builder<Product> _ choose: (GraphQL.Fields<Product>) -> GraphQL.Choice<Product, Value>
        ) -> GraphQL.Choice<Found, Value?> { .init(on: "Product", choose(.init())) }

        fileprivate func on<Value>(
            _: Maker.Type,
            @GraphQL.Builder<Maker> _ choose: (GraphQL.Fields<Maker>) -> GraphQL.Choice<Maker, Value>
        ) -> GraphQL.Choice<Found, Value?> { .init(on: "Maker", choose(.init())) }
    }

    private struct Summary: Hashable {
        var name: String
        var maker: String
    }

    extension `GraphQL.Choice Tests` {

        @Test
        func `a reply is read into exactly the fields that were chosen`() throws {
            let choice = GraphQL.Fields<Query>().product(id: "7") {
                $0.name
                $0.tags
                $0.maker { $0.name }
            }
            let request = try choice.request(named: "product")
            #expect(
                request.query == """
                    query product($id: ID!) {
                      product(id: $id) {
                        name
                        tags
                        maker {
                          name
                        }
                      }
                    }
                    """
            )
            #expect(request.json.serialize().hasSuffix(#""operationName":"product","variables":{"id":"7"}}"#))
            let reply = try choice.reply(try JSON.parse(#"{"data":{"product":{"name":"Cup","tags":["a",null],"maker":{"name":"Ada"}}}}"#))
            let product = try #require(try reply.get())
            #expect(product.0 == "Cup")
            #expect(product.1 == ["a", nil])
            #expect(product.2 == "Ada")
        }

        @Test
        func `a field chosen twice is asked for under a name of its own, with variables of its own`() throws {
            let choice = GraphQL.Fields<Query>().product(id: "7") {
                $0.image(size: 10)
                $0.image(size: 20)
                $0.image()
            }
            let request = try choice.request()
            #expect(request.query.contains("image(size: $size)\n    image_2: image(size: $size_2)\n    image_3: image\n"))
            #expect(request.query.hasPrefix("query($id: ID!, $size: Int, $size_2: Int) {"))
            #expect(request.variables == ["id": "7", "size": 10, "size_2": 20])
            let reply = try choice.reply(try JSON.parse(#"{"data":{"product":{"image":"a","image_2":"b","image_3":null}}}"#))
            let images = try #require(try reply.get())
            #expect(images == ("a", "b", nil))
        }

        @Test
        func `the members of a union are each read where the object is of their type`() throws {
            let choice = GraphQL.Fields<Query>().found {
                $0.__typename
                $0.on(Product.self) {
                    $0.name
                    $0.maker { $0.name }
                }
                .map { $0.map(Summary.init) }
                $0.on(Maker.self) { $0.name }
            }
            #expect(
                try choice.request().query == """
                    {
                      found {
                        __typename
                        ... on Product {
                          isProduct_2: __typename
                          name
                          maker {
                            name
                          }
                        }
                        ... on Maker {
                          isMaker_2: __typename
                          name_2: name
                        }
                      }
                    }
                    """
            )
            let reply = try choice.reply(
                try JSON.parse(
                    #"{"data":{"found":[{"__typename":"Product","isProduct_2":"Product","name":"Cup","maker":{"name":"Ada"}},null,{"__typename":"Maker","isMaker_2":"Maker","name_2":"Bo"}]}}"#
                )
            )
            let found = try reply.get()
            #expect(found.map { $0?.0 } == ["Product", nil, "Maker"])
            #expect(found.map { $0?.1 } == [Summary(name: "Cup", maker: "Ada"), nil, nil])
            #expect(found.map { $0?.2 } == [nil, nil, "Bo"])
        }

        @Test
        func `errors come beside the data, and are thrown where only the value is asked`() throws {
            let choice = GraphQL.Fields<Query>().product(id: "7") { $0.image() }
            let text =
                #"{"data":{"product":{"image":null}},"errors":[{"message":"late","locations":[{"line":3,"column":5}],"path":["product","image",0],"extensions":{"code":"T"}}],"extensions":{"cost":3}}"#
            let reply = try choice.reply(try JSON.parse(text))
            let error = GraphQL.Error(
                message: "late",
                locations: [.init(line: 3, column: 5)],
                path: [.field("product"), .field("image"), .index(0)],
                extensions: ["code": "T"]
            )
            #expect(reply == GraphQL.Reply(data: .some(.some(nil)), errors: [error], extensions: ["cost": 3]))
            #expect(throws: GraphQL.Failure([error])) { try reply.get() }
            #expect("\(error)" == "product.image.0: late")
        }

        @Test(arguments: [
            #"{"message":"late"}"#,
            #"{"message":"late","locations":[{"line":3,"column":5}],"path":["product",0],"extensions":{"code":"T"}}"#,
        ])
        func `an error is written as it is read`(text: String) throws {
            let json = try JSON.parse(text)
            #expect(try GraphQL.Error(json).json == json)
        }

        @Test
        func `an error's extensions are written in the order of their names`() {
            let error = GraphQL.Error(message: "late", extensions: ["b": 2, "a": 1, "c": 3])
            #expect(error.json.serialize() == #"{"message":"late","extensions":{"a":1,"b":2,"c":3}}"#)
        }

        @Test
        func `a request is sent once, and what cannot be written or read is the caller's own failure`() async throws {
            enum Refused: Swift.Error { case unwritable, unreadable, lost }
            let choice = GraphQL.Fields<Query>().product(id: "7") { $0.name }
            var sent: [GraphQL.Request] = []
            let reply = try await choice.send(.query, named: "product", unwritable: Refused.unwritable, unreadable: .unreadable) { request throws(Refused) in
                sent.append(request)
                return ["data": ["product": ["name": "Cup"]]]
            }
            #expect(try reply.get() == "Cup")
            #expect(sent == [try choice.request(named: "product")])
            await #expect(throws: Refused.unreadable) {
                try await choice.send(unwritable: Refused.unwritable, unreadable: .unreadable) { _ throws(Refused) in [] }
            }
            await #expect(throws: Refused.lost) {
                try await choice.send(unwritable: Refused.unwritable, unreadable: .unreadable) { _ throws(Refused) in throw .lost }
            }
            let endless = GraphQL.Choice<Query, String>("ratio", [.init("of", .named("Float"), Double.nan)])
            await #expect(throws: Refused.unwritable) {
                try await endless.send(unwritable: Refused.unwritable, unreadable: .unreadable) { _ throws(Refused) in throw .lost }
            }
        }

        @Test
        func `a reply without a chosen field, without data or with null for a required value is refused`() throws {
            let choice = GraphQL.Fields<Query>().product(id: "7") { $0.name }
            for text in ["{}", "[]", #"{"data":null}"#, #"{"data":{}}"#, #"{"data":{"product":{}}}"#, #"{"data":{"product":{"name":null}}}"#] {
                let json = try JSON.parse(text)
                #expect(throws: JSON.Error.self) { try choice.reply(json) }
            }
            #expect(try choice.reply(try JSON.parse(#"{"data":{"product":null}}"#)).get() == nil)
        }
    }
#endif
