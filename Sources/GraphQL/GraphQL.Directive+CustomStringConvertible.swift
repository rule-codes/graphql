extension GraphQL.Directive: CustomStringConvertible {

    public var description: String { GraphQL.Printer.text { $0.write(self) } }
}
