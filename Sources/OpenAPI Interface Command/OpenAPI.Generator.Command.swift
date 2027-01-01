#if Command
    public import Command
    public import OpenAPI_Interface

    extension OpenAPI.Generator {

        public enum Command: Command::Command.`Protocol` {

            case generate(Generate)

            case coverage(Coverage)
        }
    }

    extension OpenAPI.Generator.Command {

        public static func main() async -> Never {
            await Command::Command.main(Self.self, initial: .generate(Generate()))
        }

        public static var configuration: Command::Command.Configuration {
            .init(
                name: "generator",
                abstract: "Write a vendor's package from the vendor's own OpenAPI description, and check it against that.",
                discussion: """
                    Run it at the root of the package. The package keeps the description as the vendor published it, and a \
                    profile: a JSON object with the namespace of the package and, where wanted, the root of the paths it takes (with outside, the beginnings of further paths it takes under all their words), \
                    the spelling of its paths (the separator that splits a path word, as in chat.postMessage, and the ending \
                    that is dropped, as in .json), other names for operations (by method and path), steps (by the path up to \
                    their parameter) and types (by the vendor's name of the schema), prefixes (another beginning for the names of the schemas that share one), and values: by schema and property, the \
                    values that tell a member of a union where the description does not say them; formats: by schema and property, \
                    the format of a property the description states only in prose, or text where the format it states is wrong; further descriptions whose \
                    paths and components are joined to the first (also); the file that holds a copy of one the description refers to by a web address (copies); corrections merged into the description, where \
                    null takes a member out; and placeholders, the JSON pointers of examples and defaults whose text generate replaces by \
                    "placeholder" in the description file itself. With anonymized (true) generate rewrites the description files themselves: a string in an example stays only where it is an \
                    enum value, a date, a short number or a code and else becomes an invented one, as does a telephone number, \
                    an e-mail address or an identifier in a description. Header parameters \
                    and reply headers the package leaves out are listed by name (omitted), and path parameters that keep their slashes, where the \
                    description does not mark them, too (reserved), and those that hold a whole address with its query (addresses). In \
                    spelling, verb is the character before an action at the end of a path, as in Google's {name}:publish. \
                    A GraphQL schema is named in graphql: the file (schema), the address its requests go to (path) and, by the name \
                    of a custom scalar, the JSON Schema of its values (scalars). \
                    A service described in WSDL is named with wsdl: its file and, where wanted, its service and port, formats for its \
                    simple types by name, and parameters (headers or query) that every operation takes. \
                    Where the description is not Tests/Fixtures/openapi.json, description names its file. \
                    With arguments (true) one more module reads the arguments of each call as JSON, for MCP tools and subcommands.
                    """
            )
        }

        public static var schema: Command::Command.Schema.Definition<Self> {
            .init {
                Command::Command.Subcommand.Group {
                    Command::Command.Subcommand.Case(
                        "generate",
                        help: .init(abstract: Generate.configuration.abstract),
                        initial: { Generate() },
                        map: Self.generate
                    )
                    Command::Command.Subcommand.Case(
                        "coverage",
                        help: .init(abstract: Coverage.configuration.abstract),
                        initial: { Coverage() },
                        map: Self.coverage
                    )
                }
            }
        }

        public mutating func run() async throws(Error) {
            switch self {
            case .generate(var command): try await command.run()
            case .coverage(var command): try await command.run()
            }
        }
    }

    extension OpenAPI.Generator.Command: Swift.Equatable {}
    extension OpenAPI.Generator.Command: Swift.Hashable {}
#endif
