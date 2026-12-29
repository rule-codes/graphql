#if Interface
    import Cardinal
    public import GraphQL
    public import JSON
    public import Text

    extension GraphQL {

        public struct Error: Sendable, Hashable {

            public var message: String

            public var locations: [Text.Location]

            public var path: [Step]

            public var extensions: [String: JSON]

            public init(message: String, locations: [Text.Location] = [], path: [Step] = [], extensions: [String: JSON] = [:]) {
                self.message = message
                self.locations = locations
                self.path = path
                self.extensions = extensions
            }
        }
    }

    extension GraphQL.Error: CustomStringConvertible {

        public var description: String {
            path.isEmpty ? message : path.map(\.description).joined(separator: ".") + ": " + message
        }
    }

    extension GraphQL.Error {

        static func all(in json: JSON) throws(JSON.Error) -> [Self] {
            guard let list = json.array else { throw .typeMismatch(expected: "a list of errors", got: "another value") }
            var errors: [Self] = []
            errors.reserveCapacity(list.count)
            for entry in list { errors.append(try Self(entry)) }
            return errors
        }

        public var json: JSON {
            var members: [(String, JSON)] = [("message", .string(message))]
            if !locations.isEmpty {
                let places = locations.map { JSON.object([("line", .number($0.line.underlying)), ("column", .number(UInt($0.column.underlying)))]) }
                members.append(("locations", .array(places)))
            }
            if !path.isEmpty {
                let steps = path.map { step in
                    switch step {
                    case .field(let name): JSON.string(name)
                    case .index(let index): JSON.number(index)
                    }
                }
                members.append(("path", .array(steps)))
            }
            if !extensions.isEmpty { members.append(("extensions", .object(extensions.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }))) }
            return .object(members)
        }

        public init(_ json: JSON) throws(JSON.Error) {
            var locations: [Text.Location] = []
            for place in json["locations"].array ?? [] {
                let line = Text.Line.Number(try UInt(json: place["line"]))
                locations.append(Text.Location(line: line, column: Text.Line.Column(try UInt(json: place["column"]))))
            }
            var path: [Step] = []
            for step in json["path"].array ?? [] {
                path.append(step.isString ? .field(try String(json: step)) : .index(try Int(json: step)))
            }
            self.init(
                message: try String(json: json["message"]),
                locations: locations,
                path: path,
                extensions: json["extensions"].dictionary ?? [:]
            )
        }
    }
#endif
