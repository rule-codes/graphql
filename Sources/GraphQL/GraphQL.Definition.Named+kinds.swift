extension GraphQL.Definition.Named {

    public var isInterface: Bool {
        guard case .interface = kind else { return false }
        return true
    }

    public var isInput: Bool {
        guard case .input = kind else { return false }
        return true
    }

    public var isComposite: Bool {
        switch kind {
        case .object, .interface, .union: true
        case .scalar, .enumeration, .input: false
        }
    }

    public var interfaces: [String] {
        switch kind {
        case .object(let object), .interface(let object): object.interfaces
        case .scalar, .union, .enumeration, .input: []
        }
    }

    public var fields: [GraphQL.Definition.Field] {
        switch kind {
        case .object(let object), .interface(let object): object.fields
        case .scalar, .union, .enumeration, .input: []
        }
    }

    mutating func extend(with added: Self) -> Bool {
        switch (kind, added.kind) {
        case (.scalar, .scalar): break
        case (.object(let own), .object(let more)): kind = .object(own.joined(with: more))
        case (.interface(let own), .interface(let more)): kind = .interface(own.joined(with: more))
        case (.union(let own), .union(let more)): kind = .union(own + more)
        case (.enumeration(let own), .enumeration(let more)): kind = .enumeration(own + more)
        case (.input(let own), .input(let more)): kind = .input(own + more)
        case (.scalar, _), (.object, _), (.interface, _), (.union, _), (.enumeration, _), (.input, _): return false
        }
        directives += added.directives
        return true
    }
}

extension GraphQL.Definition.Named.Composite {

    func joined(with added: Self) -> Self { Self(interfaces: interfaces + added.interfaces, fields: fields + added.fields) }
}
