# graphql

Use this package when you read or write GraphQL, the query language of the GraphQL Foundation: a schema or a query as values, a request over HTTP, or the fields a caller chooses, with their types.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/graphql", branch: "main")`
- `.product(name: "GraphQL", package: "graphql")`
- `.product(name: "GraphQL over HTTP", package: "graphql")`, which needs `traits: ["Interface"]` on the `.package` line
- `.product(name: "GraphQL Interface", package: "graphql")`, which needs `traits: ["Interface"]` on the `.package` line

## Products

- `GraphQL` (library), the language: `GraphQL.Document` reads and writes operations, fragments, types, directives and extensions, and `GraphQL.Schema` is a document of types with its extensions applied and its references checked
- `GraphQL over HTTP` (library), the request (`query`, `operationName`, `variables`) and the reply (`data`, `errors`, `extensions`) in JSON
- `GraphQL Interface` (library), the fields a caller chooses, stated with types, from which come both the query and the value its reply is read into

## Traits

- `Interface`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Editions

Reads the edition of September 2026, and with it documents of the earlier ones from June 2018. `GraphQL over HTTP` follows the first edition of that document.

## Choosing fields

`rule-codes/openapi` writes, from a vendor's schema, an extension of `GraphQL.Fields` for each type. A caller chooses fields in a closure, and gets a value of exactly those:

```swift
let reply = try await shop.query.product(id: "7") {
    $0.name
    $0.image(size: 200)
    $0.maker { $0.name }
}
let (name, image, maker) = try reply.get()
```

- One field gives its own value, more give a tuple. `map` makes it a type of the caller: `$0.maker { $0.name }.map(Maker.init)`.
- A field chosen twice is asked for under a second name, so each choice is read by itself.
- On an interface or a union, `$0.on(Shop.Book.self) { $0.title }` gives a value where the object is of that type, and `nil` where it is not. `$0.__typename` names the type.
- Each argument is sent as a variable. One that is `nil` is not sent.
- A field that is missing from the reply, or `null` where the schema says it cannot be, is an error and no default.

`errors` can come beside data. `GraphQL.Reply` holds both, and `get()` gives the data only where there is no error, and else throws `GraphQL.Failure` with each of them.

## Left out

- Validation of a query against a schema, and that a type has every field of the interfaces it names.
- Execution, introspection and subscriptions over a connection. A subscription is read and written as any other operation.
- An argument that is sent as `null`.
