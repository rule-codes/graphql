#if Interface
    import GraphQL
    import JSON

    extension GraphQL {

        @usableFromInline
        enum Node {

            case field(String, [GraphQL.Parameter], [Node]?)

            case fragment(String, [Node])
        }
    }

    extension GraphQL.Node {

        var count: Int {
            switch self {
            case .field: 1
            case .fragment(_, let nodes): nodes.reduce(1) { $0 + $1.count }
            }
        }

        private var fields: [String] {
            switch self {
            case .field(let name, _, _): [name]
            case .fragment(_, let nodes): nodes.flatMap(\.fields)
            }
        }

        static func keys(of nodes: [Self]) -> [String] {
            let fields = Set(nodes.flatMap(\.fields))
            var used: Set<String> = []
            func free(_ name: String) -> String {
                var number = 2
                while fields.contains("\(name)_\(number)") || used.contains("\(name)_\(number)") { number += 1 }
                used.insert("\(name)_\(number)")
                return "\(name)_\(number)"
            }
            func keys(_ nodes: [Self]) -> [String] {
                nodes.flatMap { node in
                    switch node {
                    case .field(let name, _, _): [used.insert(name).inserted ? name : free(name)]
                    case .fragment(let type, let nodes): [free("is\(type)")] + keys(nodes)
                    }
                }
            }
            return keys(nodes)
        }
    }

    extension GraphQL.Node {

        static func selections(_ nodes: [Self], _ variables: inout GraphQL.Variables) throws(JSON.Error) -> [GraphQL.Selection] {
            var keys = keys(of: nodes)[...]
            return try selections(nodes, &keys, &variables)
        }

        private static func selections(
            _ nodes: [Self],
            _ keys: inout ArraySlice<String>,
            _ variables: inout GraphQL.Variables
        ) throws(JSON.Error) -> [GraphQL.Selection] {
            var selections: [GraphQL.Selection] = []
            selections.reserveCapacity(nodes.count)
            for node in nodes {
                let key = keys.removeFirst()
                switch node {
                case .field(let name, let parameters, let nested):
                    var arguments: [GraphQL.Argument] = []
                    for parameter in parameters {
                        guard let json = try parameter.json() else { continue }
                        arguments.append(GraphQL.Argument(parameter.name, .variable(variables.add(parameter, json))))
                    }
                    var below: [GraphQL.Selection]?
                    if let nested { below = try Self.selections(nested, &variables) }
                    selections.append(
                        .field(GraphQL.Selection.Field(alias: key == name ? nil : key, name: name, arguments: arguments, selections: below))
                    )

                case .fragment(let type, let nested):
                    let marker = GraphQL.Selection.field(GraphQL.Selection.Field(alias: key, name: "__typename"))
                    let below = try Self.selections(nested, &keys, &variables)
                    selections.append(.inline(GraphQL.Selection.Inline(type: type, selections: [marker] + below)))
                }
            }
            return selections
        }
    }
#endif
