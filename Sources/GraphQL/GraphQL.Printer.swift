extension GraphQL {

    struct Printer {

        private(set) var text = ""

        private var depth = 0
    }
}

extension GraphQL.Printer {

    static func text(_ write: (inout Self) -> Void) -> String {
        var printer = Self()
        write(&printer)
        return printer.text
    }

    private mutating func line() {
        text += "\n"
        text += String(repeating: "  ", count: depth)
    }

    private mutating func block<Element>(_ elements: [Element], _ write: (inout Self, Element) -> Void) {
        text += "{"
        depth += 1
        for element in elements {
            line()
            write(&self, element)
        }
        depth -= 1
        line()
        text += "}"
    }

    private mutating func describe(_ description: String?) {
        guard let description else { return }
        write(string: description)
        line()
    }

    mutating func write(_ document: GraphQL.Document) {
        for (index, definition) in document.definitions.enumerated() {
            if index > 0 { text += "\n\n" }
            write(definition)
        }
    }

    mutating func write(_ definition: GraphQL.Definition) {
        switch definition {
        case .operation(let operation): write(operation)

        case .fragment(let fragment):
            describe(fragment.description)
            text += "fragment \(fragment.name) on \(fragment.type)"
            write(fragment.directives)
            text += " "
            write(fragment.selections)

        case .root(let root):
            describe(root.description)
            text += "schema"
            write(root.directives)
            guard !root.operations.isEmpty else { return }
            text += " "
            block(root.operations) { $0.text += "\($1.kind.rawValue): \($1.type)" }

        case .type(let type): write(type)

        case .directive(let directive):
            describe(directive.description)
            text += "directive @\(directive.name)"
            write(arguments: directive.arguments)
            write(directive.directives)
            if directive.repetition == .repeatable { text += " repeatable" }
            if !directive.places.isEmpty { text += " on " + directive.places.map(\.rawValue).joined(separator: " | ") }

        case .extending(let definition):
            text += "extend "
            write(definition)
        }
    }

    private mutating func write(_ operation: GraphQL.Operation) {
        let isShort = operation == GraphQL.Operation(selections: operation.selections)
        if !isShort {
            describe(operation.description)
            text += operation.kind.rawValue
            if let name = operation.name { text += " \(name)" }
            if !operation.variables.isEmpty {
                text += "("
                for (index, variable) in operation.variables.enumerated() {
                    if index > 0 { text += ", " }
                    if let description = variable.description {
                        write(string: description, isInline: true)
                        text += " "
                    }
                    text += "$\(variable.name): \(variable.type)"
                    write(initial: variable.initial)
                    write(variable.directives)
                }
                text += ")"
            }
            write(operation.directives)
            text += " "
        }
        write(operation.selections)
    }

    private mutating func write(_ selections: [GraphQL.Selection]) { block(selections) { $0.write($1) } }

    private mutating func write(_ selection: GraphQL.Selection) {
        switch selection {
        case .field(let field):
            if let alias = field.alias { text += "\(alias): " }
            text += field.name
            write(field.arguments)
            write(field.directives)
            guard let selections = field.selections else { return }
            text += " "
            write(selections)

        case .spread(let spread):
            text += "...\(spread.fragment)"
            write(spread.directives)

        case .inline(let inline):
            text += "..."
            if let type = inline.type { text += " on \(type)" }
            write(inline.directives)
            text += " "
            write(inline.selections)
        }
    }

    private mutating func write(_ arguments: [GraphQL.Argument]) {
        guard !arguments.isEmpty else { return }
        text += "("
        write(members: arguments)
        text += ")"
    }

    private mutating func write(members: [GraphQL.Argument]) {
        for (index, member) in members.enumerated() {
            if index > 0 { text += ", " }
            text += "\(member.name): "
            write(member.value)
        }
    }

    private mutating func write(_ directives: [GraphQL.Directive]) {
        for directive in directives {
            text += " "
            write(directive)
        }
    }

    mutating func write(_ directive: GraphQL.Directive) {
        text += "@\(directive.name)"
        write(directive.arguments)
    }

    mutating func write(_ value: GraphQL.Value) {
        switch value {
        case .variable(let name): text += "$\(name)"
        case .integer(let written), .float(let written), .name(let written): text += written
        case .string(let string): write(string: string, isInline: true)
        case .boolean(let isTrue): text += "\(isTrue)"
        case .null: text += "null"

        case .list(let values):
            text += "["
            for (index, value) in values.enumerated() {
                if index > 0 { text += ", " }
                write(value)
            }
            text += "]"

        case .object(let members):
            text += "{"
            write(members: members)
            text += "}"
        }
    }

    private mutating func write(initial: GraphQL.Value?) {
        guard let initial else { return }
        text += " = "
        write(initial)
    }

    private mutating func write(_ type: GraphQL.Definition.Named) {
        describe(type.description)
        switch type.kind {
        case .scalar:
            text += "scalar \(type.name)"
            write(type.directives)

        case .object(let object), .interface(let object):
            text += type.isInterface ? "interface \(type.name)" : "type \(type.name)"
            if !object.interfaces.isEmpty { text += " implements " + object.interfaces.joined(separator: " & ") }
            write(type.directives)
            guard !object.fields.isEmpty else { return }
            text += " "
            block(object.fields) { printer, field in
                printer.describe(field.description)
                printer.text += field.name
                printer.write(arguments: field.arguments)
                printer.text += ": \(field.type)"
                printer.write(field.directives)
            }

        case .union(let members):
            text += "union \(type.name)"
            write(type.directives)
            if !members.isEmpty { text += " = " + members.joined(separator: " | ") }

        case .enumeration(let cases):
            text += "enum \(type.name)"
            write(type.directives)
            guard !cases.isEmpty else { return }
            text += " "
            block(cases) { printer, value in
                printer.describe(value.description)
                printer.text += value.name
                printer.write(value.directives)
            }

        case .input(let inputs):
            text += "input \(type.name)"
            write(type.directives)
            guard !inputs.isEmpty else { return }
            text += " "
            block(inputs) { $0.write($1) }
        }
    }

    private mutating func write(_ input: GraphQL.Definition.Input) {
        describe(input.description)
        text += "\(input.name): \(input.type)"
        write(initial: input.initial)
        write(input.directives)
    }

    private mutating func write(arguments: [GraphQL.Definition.Input]) {
        guard !arguments.isEmpty else { return }
        guard arguments.contains(where: { $0.description != nil }) else {
            text += "("
            for (index, argument) in arguments.enumerated() {
                if index > 0 { text += ", " }
                write(argument)
            }
            text += ")"
            return
        }
        text += "("
        depth += 1
        for argument in arguments {
            line()
            write(argument)
        }
        depth -= 1
        line()
        text += ")"
    }

    private mutating func write(string: String, isInline: Bool = false) {
        let scalars = string.unicodeScalars
        let isPlain = scalars.allSatisfy { $0 == "\n" || $0.value >= 0x20 && $0.value != 0x7F }
        let lines = string.split(separator: "\n", omittingEmptySubsequences: false)
        let isKept = lines.first?.first.map { $0 != " " && $0 != "\t" } == true && lines.last?.allSatisfy { $0 == " " || $0 == "\t" } == false
        guard !isInline, isPlain, isKept, string.contains("\n") else {
            write(quoted: string)
            return
        }
        text += "\"\"\""
        for part in lines {
            if part.isEmpty { text += "\n" } else { line() }
            text += part.replacing("\"\"\"", with: "\\\"\"\"")
        }
        line()
        text += "\"\"\""
    }

    private mutating func write(quoted string: String) {
        text += "\""
        for scalar in string.unicodeScalars {
            switch scalar {
            case "\"": text += "\\\""
            case "\\": text += "\\\\"
            case "\n": text += "\\n"
            case "\r": text += "\\r"
            case "\t": text += "\\t"

            case _ where scalar.value < 0x20 || scalar.value == 0x7F:
                let digits = String(scalar.value, radix: 16, uppercase: true)
                text += "\\u" + String(repeating: "0", count: 4 - digits.count) + digits

            default: text.unicodeScalars.append(scalar)
            }
        }
        text += "\""
    }
}
