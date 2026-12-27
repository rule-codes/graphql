public import Text

extension GraphQL.Document {

    public struct Error: Swift.Error, Hashable {

        public var reason: Reason

        public var location: Text.Location

        public init(_ reason: Reason, at location: Text.Location) {
            self.reason = reason
            self.location = location
        }
    }
}

extension GraphQL.Document.Error: CustomStringConvertible {

    public var description: String { "\(location): \(reason)" }
}
