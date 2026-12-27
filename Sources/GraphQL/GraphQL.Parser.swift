extension GraphQL {

    struct Parser {

        private var tokens: ArraySlice<Token>

        private var last: Token

        private var depth = 0

        init(_ tokens: [Token]) {
            self.tokens = tokens[...]
            last = tokens[tokens.endIndex - 1]
        }
    }
}

extension GraphQL.Parser {

    private var next: GraphQL.Token { tokens.first ?? last }

    private func expected(_ what: String) -> GraphQL.Document.Error { GraphQL.Document.Error(.expected(what, found: "\(next.kind)"), at: next.location) }

    private mutating func take(_ kind: GraphQL.Token.Kind) -> Bool {
        guard next.kind == kind else { return false }
        tokens = tokens.dropFirst()
        return true
    }

    private mutating func take(mark: String) -> Bool { take(.mark(mark)) }

    private mutating func expect(_ mark: String) throws(GraphQL.Document.Error) {
        guard take(mark: mark) else { throw expected("\"\(mark)\"") }
    }

    private mutating func name() throws(GraphQL.Document.Error) -> String {
        guard case .name(let name) = next.kind else { throw expected("a name") }
        tokens = tokens.dropFirst()
        return name
    }

    private mutating func list<Element>(
        from opening: String,
        to closing: String,
        _ element: (inout Self) throws(GraphQL.Document.Error) -> Element
    ) throws(GraphQL.Document.Error) -> [Element] {
        guard take(mark: opening) else { return [] }
        var elements = [try element(&self)]
        while !take(mark: closing) { elements.append(try element(&self)) }
        return elements
    }

    private mutating func nested<Element>(_ element: (inout Self) throws(GraphQL.Document.Error) -> Element) throws(GraphQL.Document.Error) -> Element {
        guard depth < Self.limit else { throw GraphQL.Document.Error(.nested(limit: Self.limit), at: next.location) }
        depth += 1
        defer { depth -= 1 }
        return try element(&self)
    }
}

extension GraphQL.Parser {

    mutating func document() throws(GraphQL.Document.Error) -> GraphQL.Document {
        var definitions = [try definition()]
        while !take(.end) { definitions.append(try definition()) }
        return GraphQL.Document(definitions)
    }

    private mutating func definition() throws(GraphQL.Document.Error) -> GraphQL.Definition {
        if next.kind == .mark("{") { return .operation(GraphQL.Operation(selections: try selections())) }
        let description = description()
        if description == nil, take(.name("extend")) { return .extending(try system(nil)) }
        guard case .name(let word) = next.kind else { throw expected("a definition") }
        if let kind = GraphQL.Operation.Kind(rawValue: word) { return .operation(try operation(kind, description)) }
        guard word == "fragment" else { return try system(description) }
        return .fragment(try fragment(description))
    }

    private mutating func description() -> String? {
        guard case .string(let text) = next.kind else { return nil }
        tokens = tokens.dropFirst()
        return text
    }

    private mutating func system(_ description: String?) throws(GraphQL.Document.Error) -> GraphQL.Definition {
        guard case .name(let word) = next.kind else { throw expected("a definition") }
        switch word {
        case "schema": return .root(try root(description))
        case "directive": return .directive(try directive(description))
        case "scalar", "type", "interface", "union", "enum", "input": return .type(try named(word, description))
        default: throw expected("a definition")
        }
    }
}

extension GraphQL.Parser {

    private mutating func operation(_ kind: GraphQL.Operation.Kind, _ description: String?) throws(GraphQL.Document.Error) -> GraphQL.Operation {
        _ = try name()
        var name: String?
        if case .name = next.kind { name = try self.name() }
        let variables = try list(from: "(", to: ")") { (parser: inout Self) throws(GraphQL.Document.Error) in try parser.variable() }
        return GraphQL.Operation(
            description: description,
            kind: kind,
            name: name,
            variables: variables,
            directives: try directives(),
            selections: try selections()
        )
    }

    private mutating func variable() throws(GraphQL.Document.Error) -> GraphQL.Variable {
        let description = description()
        try expect("$")
        let name = try name()
        try expect(":")
        return GraphQL.Variable(description: description, name: name, type: try type(), initial: try initial(), directives: try directives())
    }

    private mutating func fragment(_ description: String?) throws(GraphQL.Document.Error) -> GraphQL.Fragment {
        _ = try name()
        guard next.kind != .name("on") else { throw expected("the name of a fragment") }
        let name = try name()
        guard take(.name("on")) else { throw expected("\"on\"") }
        return GraphQL.Fragment(
            description: description,
            name: name,
            type: try self.name(),
            directives: try directives(),
            selections: try selections()
        )
    }

    private mutating func selections() throws(GraphQL.Document.Error) -> [GraphQL.Selection] {
        try expect("{")
        var selections: [GraphQL.Selection] = []
        while !take(mark: "}") {
            selections.append(try nested { (parser: inout Self) throws(GraphQL.Document.Error) in try parser.selection() })
        }
        return selections
    }

    private mutating func selection() throws(GraphQL.Document.Error) -> GraphQL.Selection {
        guard take(mark: "...") else { return .field(try field()) }
        if case .name(let name) = next.kind, name != "on" {
            _ = try self.name()
            return .spread(GraphQL.Selection.Spread(fragment: name, directives: try directives()))
        }
        let type = take(.name("on")) ? try name() : nil
        return .inline(GraphQL.Selection.Inline(type: type, directives: try directives(), selections: try selections()))
    }

    private mutating func field() throws(GraphQL.Document.Error) -> GraphQL.Selection.Field {
        var name = try name()
        var alias: String?
        if take(mark: ":") {
            alias = name
            name = try self.name()
        }
        return GraphQL.Selection.Field(
            alias: alias,
            name: name,
            arguments: try arguments(),
            directives: try directives(),
            selections: next.kind == .mark("{") ? try selections() : nil
        )
    }

    private mutating func arguments() throws(GraphQL.Document.Error) -> [GraphQL.Argument] {
        try list(from: "(", to: ")") { (parser: inout Self) throws(GraphQL.Document.Error) in try parser.argument() }
    }

    private mutating func argument() throws(GraphQL.Document.Error) -> GraphQL.Argument {
        let name = try name()
        try expect(":")
        return GraphQL.Argument(name, try nested { (parser: inout Self) throws(GraphQL.Document.Error) in try parser.value() })
    }

    private mutating func directives() throws(GraphQL.Document.Error) -> [GraphQL.Directive] {
        var directives: [GraphQL.Directive] = []
        while take(mark: "@") { directives.append(GraphQL.Directive(try name(), arguments: try arguments())) }
        return directives
    }

    private mutating func value() throws(GraphQL.Document.Error) -> GraphQL.Value {
        let kind = next.kind
        switch kind {
        case .mark("$"):
            tokens = tokens.dropFirst()
            return .variable(try name())

        case .mark("["):
            tokens = tokens.dropFirst()
            var values: [GraphQL.Value] = []
            while !take(mark: "]") { values.append(try nested { (parser: inout Self) throws(GraphQL.Document.Error) in try parser.value() }) }
            return .list(values)

        case .mark("{"):
            tokens = tokens.dropFirst()
            var fields: [GraphQL.Argument] = []
            while !take(mark: "}") { fields.append(try argument()) }
            return .object(fields)

        case .integer(let text):
            tokens = tokens.dropFirst()
            return .integer(text)

        case .float(let text):
            tokens = tokens.dropFirst()
            return .float(text)

        case .string(let text):
            tokens = tokens.dropFirst()
            return .string(text)

        case .name(let word):
            tokens = tokens.dropFirst()
            return switch word {
            case "true": .boolean(true)
            case "false": .boolean(false)
            case "null": .null
            default: .name(word)
            }

        case .mark, .end: throw expected("a value")
        }
    }

    private mutating func type() throws(GraphQL.Document.Error) -> GraphQL.Reference {
        let type: GraphQL.Reference
        if take(mark: "[") {
            type = .list(try nested { (parser: inout Self) throws(GraphQL.Document.Error) in try parser.type() })
            try expect("]")
        } else {
            type = .named(try name())
        }
        return take(mark: "!") ? .required(type) : type
    }

    private mutating func initial() throws(GraphQL.Document.Error) -> GraphQL.Value? { take(mark: "=") ? try value() : nil }
}

extension GraphQL.Parser {

    private mutating func root(_ description: String?) throws(GraphQL.Document.Error) -> GraphQL.Definition.Root {
        _ = try name()
        let directives = try directives()
        let operations = try list(from: "{", to: "}") { (parser: inout Self) throws(GraphQL.Document.Error) in
            guard case .name(let word) = parser.next.kind, let kind = GraphQL.Operation.Kind(rawValue: word) else {
                throw parser.expected("query, mutation or subscription")
            }
            _ = try parser.name()
            try parser.expect(":")
            return GraphQL.Definition.Root.Entry(kind, try parser.name())
        }
        return GraphQL.Definition.Root(description: description, directives: directives, operations: operations)
    }

    private mutating func directive(_ description: String?) throws(GraphQL.Document.Error) -> GraphQL.Definition.Directive {
        _ = try name()
        try expect("@")
        let name = try name()
        let arguments = try inputs(from: "(", to: ")")
        let directives = try directives()
        let repetition: GraphQL.Definition.Directive.Repetition = take(.name("repeatable")) ? .repeatable : .single
        var places: [GraphQL.Definition.Directive.Place] = []
        if take(.name("on")) {
            _ = take(mark: "|")
            repeat { places.append(try place()) } while take(mark: "|")
        } else if directives.isEmpty {
            throw expected("\"on\"")
        }
        return GraphQL.Definition.Directive(
            description: description,
            name: name,
            arguments: arguments,
            directives: directives,
            repetition: repetition,
            places: places
        )
    }

    private mutating func place() throws(GraphQL.Document.Error) -> GraphQL.Definition.Directive.Place {
        guard case .name(let word) = next.kind, let place = GraphQL.Definition.Directive.Place(rawValue: word) else {
            throw expected("a directive location")
        }
        _ = try name()
        return place
    }

    private mutating func named(_ word: String, _ description: String?) throws(GraphQL.Document.Error) -> GraphQL.Definition.Named {
        _ = try name()
        let name = try name()
        let interfaces = word == "type" || word == "interface" ? try interfaces() : []
        let directives = try directives()
        let kind: GraphQL.Definition.Named.Kind
        switch word {
        case "type": kind = .object(.init(interfaces: interfaces, fields: try fields()))
        case "interface": kind = .interface(.init(interfaces: interfaces, fields: try fields()))
        case "union": kind = .union(try members())
        case "enum": kind = .enumeration(try list(from: "{", to: "}") { (parser: inout Self) throws(GraphQL.Document.Error) in try parser.enumerated() })
        case "input": kind = .input(try inputs(from: "{", to: "}"))
        default: kind = .scalar
        }
        return GraphQL.Definition.Named(description: description, name: name, directives: directives, kind: kind)
    }

    private mutating func interfaces() throws(GraphQL.Document.Error) -> [String] {
        guard take(.name("implements")) else { return [] }
        _ = take(mark: "&")
        var interfaces: [String] = []
        repeat { interfaces.append(try name()) } while take(mark: "&")
        return interfaces
    }

    private mutating func members() throws(GraphQL.Document.Error) -> [String] {
        guard take(mark: "=") else { return [] }
        _ = take(mark: "|")
        var members: [String] = []
        repeat { members.append(try name()) } while take(mark: "|")
        return members
    }

    private mutating func fields() throws(GraphQL.Document.Error) -> [GraphQL.Definition.Field] {
        try list(from: "{", to: "}") { (parser: inout Self) throws(GraphQL.Document.Error) in
            let description = parser.description()
            let name = try parser.name()
            let arguments = try parser.inputs(from: "(", to: ")")
            try parser.expect(":")
            return GraphQL.Definition.Field(
                description: description,
                name: name,
                arguments: arguments,
                type: try parser.type(),
                directives: try parser.directives()
            )
        }
    }

    private mutating func inputs(from opening: String, to closing: String) throws(GraphQL.Document.Error) -> [GraphQL.Definition.Input] {
        try list(from: opening, to: closing) { (parser: inout Self) throws(GraphQL.Document.Error) in
            let description = parser.description()
            let name = try parser.name()
            try parser.expect(":")
            return GraphQL.Definition.Input(
                description: description,
                name: name,
                type: try parser.type(),
                initial: try parser.initial(),
                directives: try parser.directives()
            )
        }
    }

    private mutating func enumerated() throws(GraphQL.Document.Error) -> GraphQL.Definition.Case {
        let description = description()
        guard case .name(let name) = next.kind, !["true", "false", "null"].contains(name) else { throw expected("a value of the enumeration") }
        _ = try self.name()
        return GraphQL.Definition.Case(description: description, name: name, directives: try directives())
    }
}

extension GraphQL.Parser {

    private static let limit = 256
}
