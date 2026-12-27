extension GraphQL.Definition: CustomStringConvertible {

    public var description: String { GraphQL.Printer.text { $0.write(self) } }
}
