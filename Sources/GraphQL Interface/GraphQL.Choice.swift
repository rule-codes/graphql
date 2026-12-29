#if Interface
    public import GraphQL
    public import GraphQL_over_HTTP
    public import JSON

    extension GraphQL {

        public struct Choice<Object, Value> {

            @usableFromInline
            let nodes: Nodes

            @usableFromInline
            let prepared: () -> Read

            @inlinable
            init(_ nodes: Nodes, prepared: @escaping () -> Read) {
                self.nodes = nodes
                self.prepared = prepared
            }
        }
    }

    extension GraphQL.Choice {

        @usableFromInline
        typealias Read = (JSON, ArraySlice<String>) throws(JSON.Error) -> Value

        @usableFromInline
        static func value(_ key: String?, in json: JSON) throws(JSON.Error) -> JSON {
            guard let key else { throw .unknown }
            let value = json[key]
            guard !value.isNull || json.object?.contains(where: { $0.key == key }) == true else { throw .missingKey(key) }
            return value
        }

        @usableFromInline
        func reader() -> GraphQL.Reader<Value> {
            let keys = GraphQL.Node.keys(of: nodes.list)
            let read = prepared()
            return GraphQL.Reader { (json: JSON) throws(JSON.Error) in
                guard json.isObject else { throw .typeMismatch(expected: "an object", got: "another value") }
                return try read(json, keys[...])
            }
        }
    }

    extension GraphQL.Choice {

        @inlinable
        public init(_ field: String, _ parameters: [GraphQL.Parameter] = []) where Value: JSON.Coded {
            self.init(.one(.field(field, parameters, nil))) {
                { (json: JSON, keys: ArraySlice<String>) throws(JSON.Error) in try Value.coder.parse(json: try Self.value(keys.first, in: json)) }
            }
        }

        @inlinable
        public init<Nested, Inner>(
            _ field: String,
            _ parameters: [GraphQL.Parameter] = [],
            choosing nested: GraphQL.Choice<Nested, Inner>,
            as shape: @escaping (GraphQL.Reader<Inner>) -> GraphQL.Reader<Value>
        ) {
            self.init(.one(.field(field, parameters, nested.nodes.list))) {
                let reader = shape(nested.reader())
                return { (json: JSON, keys: ArraySlice<String>) throws(JSON.Error) in try reader.read(try Self.value(keys.first, in: json)) }
            }
        }

        @inlinable
        public init<Nested, Inner>(on type: String, _ nested: GraphQL.Choice<Nested, Inner>) where Value == Inner? {
            self.init(.one(.fragment(type, nested.nodes.list))) {
                let read = nested.prepared()
                return { (json: JSON, keys: ArraySlice<String>) throws(JSON.Error) in
                    guard let key = keys.first, !json[key].isNull else { return nil }
                    return try read(json, keys.dropFirst())
                }
            }
        }

        public func map<Other>(_ transform: @escaping (Value) -> Other) -> GraphQL.Choice<Object, Other> {
            let prepared = prepared
            return GraphQL.Choice<Object, Other>(nodes) {
                let read = prepared()
                return { (json: JSON, keys: ArraySlice<String>) throws(JSON.Error) in transform(try read(json, keys)) }
            }
        }
    }

    extension GraphQL.Choice {

        public func request(_ kind: GraphQL.Operation.Kind = .query, named name: String? = nil) throws(JSON.Error) -> GraphQL.Request {
            var variables = GraphQL.Variables()
            let selections = try GraphQL.Node.selections(nodes.list, &variables)
            let operation = GraphQL.Operation(kind: kind, name: name, variables: variables.stated, selections: selections)
            let values = variables.values
            return GraphQL.Request(query: "\(GraphQL.Definition.operation(operation))", operationName: name, variables: values.isEmpty ? nil : .object(values))
        }

        public func reply(_ json: JSON) throws(JSON.Error) -> GraphQL.Reply<Value> {
            let reader = reader()
            return try GraphQL.Reply(json) { (data: JSON) throws(JSON.Error) in try reader.read(data) }
        }

        public func send<Failure>(
            _ kind: GraphQL.Operation.Kind = .query,
            named name: String? = nil,
            unwritable: Failure,
            unreadable: Failure,
            over transport: (GraphQL.Request) async throws(Failure) -> JSON
        ) async throws(Failure) -> GraphQL.Reply<Value> {
            let request: GraphQL.Request
            do throws(JSON.Error) {
                request = try self.request(kind, named: name)
            } catch {
                throw unwritable
            }
            let json = try await transport(request)
            do throws(JSON.Error) {
                return try reply(json)
            } catch {
                throw unreadable
            }
        }
    }
#endif
