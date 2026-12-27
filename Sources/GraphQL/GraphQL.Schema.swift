extension GraphQL {

    public struct Schema: Sendable, Hashable {

        public let root: GraphQL.Definition.Root

        public let types: [GraphQL.Definition.Named]

        public let directives: [GraphQL.Definition.Directive]

        private let places: [String: Int]
    }
}

extension GraphQL.Schema {

    public subscript(name: String) -> GraphQL.Definition.Named? { places[name].map { types[$0] } }

    public func root(_ kind: GraphQL.Operation.Kind) -> GraphQL.Definition.Named? {
        root.operations.first { $0.kind == kind }.flatMap { self[$0.type] }
    }

    public func possible(_ type: GraphQL.Definition.Named) -> [GraphQL.Definition.Named] {
        switch type.kind {
        case .object: [type]
        case .union(let members): members.compactMap { self[$0] }
        case .interface: types.filter { $0.interfaces.contains(type.name) && !$0.isInterface }
        case .scalar, .enumeration, .input: []
        }
    }
}

extension GraphQL.Schema {

    public static let scalars = ["Int", "Float", "String", "Boolean", "ID"]

    public init(_ document: GraphQL.Document) throws(GraphQL.Schema.Error) {
        var root: GraphQL.Definition.Root?
        var types: [GraphQL.Definition.Named] = []
        var places: [String: Int] = [:]
        var directives: [GraphQL.Definition.Directive] = []
        for definition in document.definitions {
            switch definition {
            case .operation, .fragment: throw .executable

            case .root(let stated):
                guard root == nil else { throw .repeated("schema") }
                root = stated

            case .type(let type):
                guard places[type.name] == nil else { throw .repeated(type.name) }
                places[type.name] = types.count
                types.append(type)

            case .directive(let directive):
                guard !directives.contains(where: { $0.name == directive.name }) else { throw .repeated("@\(directive.name)") }
                directives.append(directive)

            case .extending: break
            }
        }
        for name in Self.scalars where places[name] == nil {
            places[name] = types.count
            types.append(GraphQL.Definition.Named(name: name, kind: .scalar))
        }
        var isStated = root != nil
        var whole = root ?? GraphQL.Definition.Root()
        for case .extending(let added) in document.definitions {
            switch added {
            case .root(let added):
                whole.directives += added.directives
                whole.operations += added.operations
                isStated = isStated || !added.operations.isEmpty

            case .type(let added):
                guard let place = places[added.name], types[place].extend(with: added) else { throw .unknown(added.name) }

            case .directive(let added):
                guard let place = directives.firstIndex(where: { $0.name == added.name }) else { throw .unknown("@\(added.name)") }
                directives[place].directives += added.directives

            case .operation, .fragment, .extending: throw .executable
            }
        }
        if !isStated {
            whole.operations = GraphQL.Operation.Kind.allCases.compactMap { kind in
                let name = kind.rawValue.prefix(1).uppercased() + kind.rawValue.dropFirst()
                return places[name] == nil ? nil : GraphQL.Definition.Root.Entry(kind, name)
            }
        }
        self.init(root: whole, types: types, directives: directives, places: places)
        try check()
    }

    private func check() throws(GraphQL.Schema.Error) {
        for entry in root.operations {
            guard case .object? = self[entry.type]?.kind else { throw .unfit(entry.type, at: "schema.\(entry.kind.rawValue)") }
        }
        guard Set(root.operations.map(\.kind)).count == root.operations.count else { throw .repeated("schema") }
        for type in types {
            for name in type.interfaces {
                guard case .interface? = self[name]?.kind else { throw .unfit(name, at: type.name) }
            }
            switch type.kind {
            case .scalar: break

            case .object(let object), .interface(let object):
                try check(object.fields.map(\.name), of: type.name)
                for field in object.fields {
                    let place = "\(type.name).\(field.name)"
                    guard let given = self[field.type.name], !given.isInput else { throw .unfit(field.type.name, at: place) }
                    try check(field.arguments, at: place)
                }

            case .union(let members):
                try check(members, of: type.name)
                for name in members {
                    guard case .object? = self[name]?.kind else { throw .unfit(name, at: type.name) }
                }

            case .enumeration(let cases): try check(cases.map(\.name), of: type.name)
            case .input(let inputs): try check(inputs, at: type.name)
            }
        }
        for directive in directives { try check(directive.arguments, at: "@\(directive.name)") }
    }

    private func check(_ inputs: [GraphQL.Definition.Input], at place: String) throws(GraphQL.Schema.Error) {
        try check(inputs.map(\.name), of: place)
        for input in inputs {
            guard let taken = self[input.type.name], !taken.isComposite else { throw .unfit(input.type.name, at: "\(place).\(input.name)") }
        }
    }

    private func check(_ names: [String], of place: String) throws(GraphQL.Schema.Error) {
        var seen: Set<String> = []
        for name in names {
            guard seen.insert(name).inserted else { throw .repeated("\(place).\(name)") }
        }
    }
}
