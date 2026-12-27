# Library over GraphQL

Written by the generator from the vendor's schema. The descriptions and the directives are the vendor's.

The catalogue of an invented library.

## Directives

- `@scope`. The scope a key must have to ask for this.
  - `name`: `String!`
- `@limit`. How many calls a minute are answered.
  - `calls`: `Int!`

## Queries

### `query.book(id:_:)`

Gives `Book`.

One book, by its number.

Directive: `@scope(name: "books:read")`.

Directive: `@limit(calls: 60)`.

- `id`: `ID!`

### `query.books(first:after:filter:order:_:)`

Gives `BookPage!`.

Directive: `@scope(name: "books:read")`.

- `first`: `Int`, `10` where it is left out
- `after`: `String`
- `filter`: `BookFilter`
- `order`: `[Order!]`

### `query.search(text:_:)`

Gives `[Found!]!`.

- `text`: `String!`

### `query.node(id:_:)`

Gives `Node`.

- `id`: `ID!`

### `query.shelves()`

Gives `[[String!]!]`.

### `query.open()`

Gives `Boolean!`.

### `query.genres()`

Gives `[Genre!]!`.

### `query.everything(_:)`

Gives `[Book]`.

Every book.

Deprecated: Use "books".

## Mutations

### `mutation.lend(book:to:until:note:_:)`

Gives `Loan!`.

Directive: `@scope(name: "desk:write")`.

Directive: `@scope(name: "books:read")`.

- `book`: `ID!`
- `to`: `PersonInput!`
- `until`: `Moment`
- `note`: `Anything`

### `mutation.find(by:_:)`

Gives `Person`.

- `by`: `PersonKey!`

## Types

### `Moment`

A scalar.

Directive: `@specifiedBy(url: "https://example.com/moment")`.

### `Price`

A scalar.

### `Anything`

A scalar.

### `Node`

An interface.

- `id`: `ID!`

### `Book`

A type that is also `Node`.

Directive: `@scope(name: "books:read")`.

- `id`: `ID!`
- `title`: `String!`
  - `language`: `String`
- `genre`: `Genre`
- `author`: `Person!`
- `coAuthors`: `[Person]!`
- `price`: `Price`
- `rating`: `Float`
- `pages`: `Int!`
- `added`: `Moment!`
- `extra`: `Anything`
- `isbn`: `String`. Deprecated.
- `class`: `String`
- `self`: `Book`

### `Person`

A type that is also `Node`.

- `id`: `ID!`
- `name`: `String!`
- `books`: `[Book!]!`
  - `first`: `Int`

### `BookPage`

A type.

- `nodes`: `[Book!]!`
- `next`: `String`

### `Loan`

A type.

- `book`: `Book!`
- `until`: `Moment`

### `Found`

One of `Book`, `Person`.

### `Genre`

An enumeration.

- `NOVEL`
- `POETRY`. Verse.
- `NON_FICTION`. Deprecated: Use the others.

### `Order`

An enumeration.

- `TITLE_ASC`
- `TITLE_DESC`

### `BookFilter`

An input.

- `genre`: `Genre`
- `titles`: `[String]`
- `addedAfter`: `Moment`
- `priceBelow`: `Price`
- `any`: `[BookFilter!]`
- `not`: `BookFilter`

### `PersonInput`

An input.

- `name`: `String!`
- `card`: `Int!`, `0` where it is left out

### `PersonKey`

An input that holds exactly one of these.

Directive: `@oneOf`.

- `id`: `ID`
- `name`: `String`
- `card`: `Int`

## Left out

- subscription returned: a subscription needs a connection that stays open.
