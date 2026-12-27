extension GraphQL.Definition.Directive {

    public enum Place: String, Sendable, Hashable, CaseIterable {

        case query = "QUERY"

        case mutation = "MUTATION"

        case subscription = "SUBSCRIPTION"

        case field = "FIELD"

        case fragmentDefinition = "FRAGMENT_DEFINITION"

        case fragmentSpread = "FRAGMENT_SPREAD"

        case inlineFragment = "INLINE_FRAGMENT"

        case variableDefinition = "VARIABLE_DEFINITION"

        case schema = "SCHEMA"

        case scalar = "SCALAR"

        case object = "OBJECT"

        case fieldDefinition = "FIELD_DEFINITION"

        case argumentDefinition = "ARGUMENT_DEFINITION"

        case interface = "INTERFACE"

        case union = "UNION"

        case enumeration = "ENUM"

        case enumerationValue = "ENUM_VALUE"

        case inputObject = "INPUT_OBJECT"

        case inputFieldDefinition = "INPUT_FIELD_DEFINITION"

        case directiveDefinition = "DIRECTIVE_DEFINITION"
    }
}
