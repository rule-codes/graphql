import Text

extension GraphQL {

    struct Token {

        let kind: Kind

        let location: Text.Location
    }
}
