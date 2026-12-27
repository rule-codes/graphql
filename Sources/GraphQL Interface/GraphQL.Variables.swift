#if Interface
    import GraphQL
    import JSON

    extension GraphQL {

        struct Variables {

            private(set) var stated: [GraphQL.Variable] = []

            private(set) var values: [(String, JSON)] = []

            private var names: Set<String> = []
        }
    }

    extension GraphQL.Variables {

        mutating func add(_ parameter: GraphQL.Parameter, _ json: JSON) -> String {
            var name = parameter.name
            var number = 2
            while !names.insert(name).inserted {
                name = "\(parameter.name)_\(number)"
                number += 1
            }
            values.append((name, json))
            stated.append(GraphQL.Variable(name: name, type: parameter.type))
            return name
        }
    }
#endif
