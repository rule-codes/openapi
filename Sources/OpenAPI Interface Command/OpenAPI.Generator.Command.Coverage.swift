#if Command
    public import Command
    public import OpenAPI_Interface
    import File_System

    extension OpenAPI.Generator.Command {

        public struct Coverage: Sendable, Hashable, Command::Command.`Protocol` {

            public var places: Places

            public var sources: String

            public init(places: Places = Places(), sources: String = "Sources") {
                self.places = places
                self.sources = sources
            }
        }
    }

    extension OpenAPI.Generator.Command.Coverage {

        public typealias Failure = OpenAPI.Generator.Command.Error

        public static var configuration: Command::Command.Configuration {
            .init(
                name: "coverage",
                abstract: "List each operation, header parameter and reply header of the description the package does not have, and each body or reply without a model."
            )
        }

        public static var schema: Command::Command.Schema.Definition<Self> {
            .init {
                Command::Command.Group(\.places, schema: OpenAPI.Generator.Command.Places.schema)
                Command::Command.Option(
                    \.sources,
                    name: .long(.literal("sources")),
                    placeholder: "folder",
                    help: .init(abstract: "The folder whose Swift files hold the package's routes (default: Sources).")
                )
            }
        }

        public mutating func run() async throws(OpenAPI.Generator.Command.Error) {
            let output = try places.generator().written()
            var texts: [String] = []
            for file in try OpenAPI.Generator.Command.Places.files(in: sources) {
                do throws(File.System.Read.Full.Error) {
                    texts.append(String(decoding: try file.read.bytes().map(\.underlying), as: UTF8.self))
                } catch {
                    throw .file(String(file.path), error)
                }
            }
            let coverage = OpenAPI.Generator.Coverage(output, sources: texts)
            guard coverage.isComplete else { throw .incomplete(coverage) }
            print("all \(output.record.operations.count) operations of the description are in \(sources)")
            if !coverage.description.isEmpty { print(coverage) }
        }
    }
#endif
