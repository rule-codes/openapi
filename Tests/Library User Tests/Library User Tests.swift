#if Compiled
    import Library
    import Testing

    @Suite struct `Library User Tests` {}

    private struct Card: Hashable {
        var title: String
        var genre: Library.Genre?
        var author: String
    }

    extension `Library User Tests` {

        static func library(
            asking expected: String,
            with variables: JSON?,
            answering reply: JSON
        ) -> Library.Path {
            Library.Path.stub { target, sent in
                #expect(target == "/graphql")
                #expect(sent["query"] == .string(expected))
                #expect(sent["variables"] == variables ?? .null)
                return reply
            }
        }
    }

    extension `Library User Tests` {

        @Test
        func `a book is asked for with the fields that were chosen, and read into them`() async throws {
            let query = """
                query book($id: ID!, $language: String) {
                  book(id: $id) {
                    title(language: $language)
                    genre
                    author {
                      name
                    }
                    added
                    price
                  }
                }
                """
            let library = Self.library(
                asking: query,
                with: ["id": "7", "language": "nl"],
                answering: [
                    "data": [
                        "book": [
                            "title": "Max", "genre": "SATIRE", "author": ["name": "Ada"], "added": "2026-12-27T10:00:00Z",
                            "price": ["amount": "1.50", "currency": "EUR"],
                        ]
                    ]
                ]
            )
            let reply = try await library.query.book(id: "7") {
                $0.title(language: "nl")
                $0.genre
                $0.author { $0.name }
                $0.added
                $0.price
            }
            let book = try #require(try reply.get())
            #expect(book.0 == "Max")
            #expect(book.1 == .other("SATIRE"))
            #expect(book.2 == "Ada")
            #expect(book.3.value != nil)
            #expect(book.4 == Library.Price(amount: .init(text: "1.50"), currency: "EUR"))
        }

        @Test
        func `an input, its enumerations and its scalars are sent as variables`() async throws {
            let query = """
                query books($first: Int, $filter: BookFilter, $order: [Order!]) {
                  books(first: $first, filter: $filter, order: $order) {
                    nodes {
                      title
                      genre
                      author {
                        name
                      }
                    }
                    next
                  }
                }
                """
            let library = Self.library(
                asking: query,
                with: [
                    "first": 2,
                    "filter": ["genre": "NON_FICTION", "titles": ["a", nil], "addedAfter": "2026-01-01T00:00:00Z", "not": ["genre": "POETRY"]],
                    "order": ["TITLE_ASC"],
                ],
                answering: ["data": ["books": ["nodes": [["title": "Max", "genre": nil, "author": ["name": "Ada"]]], "next": nil]]]
            )
            let filter = Library.BookFilter(
                genre: .nonFiction,
                titles: ["a", nil],
                addedAfter: .init(text: "2026-01-01T00:00:00Z"),
                not: .init(.init(genre: .poetry))
            )
            let (cards, next) = try await library.query.books(first: 2, filter: filter, order: [.titleAsc]) {
                $0.nodes {
                    $0.title()
                    $0.genre
                    $0.author { $0.name }
                }
                .map { $0.map { Card(title: $0.0, genre: $0.1, author: $0.2) } }
                $0.next
            }.get()
            #expect(cards == [Card(title: "Max", genre: nil, author: "Ada")])
            #expect(next == nil)
        }

        @Test
        func `a mutation takes an input that holds one of its fields`() async throws {
            let library = Self.library(
                asking: "mutation find($by: PersonKey!) {\n  find(by: $by) {\n    id\n  }\n}",
                with: ["by": ["card": 12]],
                answering: ["data": ["find": ["id": "3"]]]
            )
            #expect(try await library.mutation.find(by: .card(.init(card: 12))) { $0.id }.get() == "3")
        }

        @Test
        func `a union is read by the type of each object, and a plain field needs no choice`() async throws {
            let library = Self.library(
                asking: """
                    query search($text: String!) {
                      search(text: $text) {
                        ... on Book {
                          isBook_2: __typename
                          pages
                        }
                        ... on Person {
                          isPerson_2: __typename
                          name
                        }
                      }
                    }
                    """,
                with: ["text": "a"],
                answering: ["data": ["search": [["isBook_2": "Book", "pages": 9], ["isPerson_2": "Person", "name": "Ada"]]]]
            )
            let found = try await library.query.search(text: "a") {
                $0.on(Library.Book.self) { $0.pages }
                $0.on(Library.Person.self) { $0.name }
            }.get()
            #expect(found.map(\.0) == [9, nil])
            #expect(found.map(\.1) == [nil, "Ada"])
            let open = Self.library(asking: "query open {\n  open\n}", with: nil, answering: ["data": ["open": true]])
            #expect(try await open.query.open().get())
        }

        @Test
        func `errors come beside the data, and a reply that is none is unreadable`() async throws {
            let query = "query node($id: ID!) {\n  node(id: $id) {\n    id\n  }\n}"
            let late = Self.library(asking: query, with: ["id": "1"], answering: ["data": ["node": nil], "errors": [["message": "late", "path": ["node"]]]])
            let reply = try await late.query.node(id: "1") { $0.id }
            #expect(reply.data == .some(nil))
            #expect(reply.errors == [GraphQL.Error(message: "late", path: [.field("node")])])
            #expect(throws: GraphQL.Failure.self) { try reply.get() }
            let broken = Self.library(asking: query, with: ["id": "1"], answering: ["data": ["node": [:]]])
            await #expect(throws: Library.Failure.unreadable) { try await broken.query.node(id: "1") { $0.id } }
        }
    }
#endif
