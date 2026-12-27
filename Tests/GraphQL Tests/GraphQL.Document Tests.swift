import GraphQL
import Testing

@Suite struct `GraphQL.Document Tests` {}

extension `GraphQL.Document Tests` {

    static let schema = #"""
        """
        A shop.

          Indented, with \""" inside.
        """
        schema @link(url: "https://example.com", import: ["@key", {name: "x"}]) {
          query: Root
          mutation: Change
        }

        "Who may ask."
        directive @scope(
          name: String! = "read"
          "How many."
          limit: Int
        ) repeatable on FIELD_DEFINITION | OBJECT

        directive @old @deprecated(reason: "gone") on FIELD

        scalar Barcode @specifiedBy(url: "https://example.com/barcode")

        interface Node {
          id: ID!
        }

        type Root implements Node & Named @scope(name: "all") {
          id: ID!
          "One product."
          product(
            id: ID!
            "Which size."
            sizes: [Size!]! = [SMALL]
          ): Product @scope(name: "read", limit: -5) @deprecated
          ratio(of: Float = 1.5e3, filter: Filter = {name: "a", tags: [], open: true, of: null}): [[Float!]]!
        }

        type Empty

        union Found @scope = Root | Empty

        enum Size {
          SMALL
          "Not small."
          LARGE @deprecated(reason: "say \"no\"\\ \t\u0001")
        }

        input Filter @oneOf {
          name: String
          tags: [String!] = ["x"]
        }

        extend type Empty implements Node {
          id: ID!
        }

        extend schema @link(url: "b")

        extend directive @old @deprecated
        """#

    static func location(of text: String) -> String? {
        do throws(GraphQL.Document.Error) {
            _ = try GraphQL.Document(text)
            return nil
        } catch {
            return "\(error)"
        }
    }
}

extension `GraphQL.Document Tests` {

    @Test
    func `a schema is written as it was read`() throws {
        #expect("\(try GraphQL.Document(Self.schema))" == Self.schema)
    }

    @Test
    func `a query is written as it was read`() throws {
        let text = #"""
            query Find($id: ID! = "a", $sizes: [Size!] @old) @live {
              found: product(id: $id, sizes: $sizes, at: {x: [1, 2.5, RED]}) @include(if: true) {
                ...Parts @skip(if: false)
                ... on Product {
                  name
                }
                ... @old {
                  id
                }
              }
            }

            fragment Parts on Product {
              name
            }

            {
              name
            }

            subscription {
            }
            """#
        #expect("\(try GraphQL.Document(text))" == text)
    }

    @Test
    func `commas, comments, a byte order mark and every line ending are left out`() throws {
        let text = "\u{FEFF}# first\r\n{ a, b,, # rest \"\"\" }\r c(x:1,y:2)\n}"
        #expect("\(try GraphQL.Document(text))" == "{\n  a\n  b\n  c(x: 1, y: 2)\n}")
    }

    @Test
    func `a block string loses its common indentation and its blank ends`() throws {
        let text = "\"\"\"\n\n      Hello,\n        World!\n\n      Yours,\n        GraphQL.\n   \n\"\"\" scalar A"
        guard case .type(let type)? = try GraphQL.Document(text).definitions.first else { throw GraphQL.Schema.Error.executable }
        #expect(type.description == "Hello,\n  World!\n\nYours,\n  GraphQL.")
    }

    @Test
    func `escapes stand for their characters, surrogate pairs included`() throws {
        let text = #"{ a(x: "\"\\\/\b\f\n\r\t\u0041\u{1F600}\uD83D\uDE00é") }"#
        guard case .operation(let operation)? = try GraphQL.Document(text).definitions.first,
            case .field(let field)? = operation.selections.first
        else { throw GraphQL.Schema.Error.executable }
        #expect(field.arguments.first?.value == .string("\"\\/\u{8}\u{C}\n\r\tA😀😀é"))
    }

    @Test(arguments: [
        ("{ a(x: 01) }", "a number that GraphQL does not write so"),
        ("{ a(x: 1a) }", "a number that GraphQL does not write so"),
        ("{ a(x: 1.) }", "a number that GraphQL does not write so"),
        ("{ a(x: \"b\n\") }", "a string without its end"),
        ("{ a(x: \"\\uD83D\") }", "an escape that stands for no character"),
        ("{ a(x: \"\\q\") }", "an escape that stands for no character"),
        ("{ a ? }", "a character that begins no token"),
        ("{ a", "expected a name, found the end"),
        ("type A { }", "expected a name, found \"}\""),
        ("enum A { true }", "expected a value of the enumeration, found \"true\""),
        ("fragment on on A { b }", "expected the name of a fragment, found \"on\""),
        ("directive @a", "expected \"on\", found the end"),
        ("", "expected a definition, found the end"),
    ])
    func `a text that is no GraphQL is refused with its reason`(text: String, reason: String) {
        #expect(Self.location(of: text)?.hasSuffix(reason) == true)
    }

    @Test
    func `a text nested without end is refused`() {
        let deep = "{ a(x: " + String(repeating: "[", count: 100_000)
        #expect(Self.location(of: deep)?.hasSuffix("nested deeper than 256") == true)
    }
}
