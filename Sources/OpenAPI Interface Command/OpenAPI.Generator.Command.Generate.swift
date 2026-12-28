#if Command
    public import Command
    public import OpenAPI_Interface
    import File_System

    extension OpenAPI.Generator.Command {

        public struct Generate: Sendable, Hashable, Command::Command.`Protocol` {

            public var places: Places

            public var record: String

            public var output: String

            public var counts: String

            public var documentation: String

            public init(
                places: Places = Places(),
                record: String = "Tests/Fixtures/record.json",
                output: String = "Sources",
                counts: String = "Tests/Allocations",
                documentation: String = "Tests/Fixtures/graphql.md"
            ) {
                self.places = places
                self.record = record
                self.output = output
                self.counts = counts
                self.documentation = documentation
            }
        }
    }

    extension OpenAPI.Generator.Command.Generate {

        public typealias Failure = OpenAPI.Generator.Command.Error

        public static var configuration: Command::Command.Configuration {
            .init(
                name: "generate",
                abstract: "Write the package's Swift files and the record of their names; refuse when a recorded name would change."
            )
        }

        public static var schema: Command::Command.Schema.Definition<Self> {
            .init {
                Command::Command.Group(\.places, schema: OpenAPI.Generator.Command.Places.schema)
                Command::Command.Option(
                    \.record,
                    name: .long(.literal("record")),
                    placeholder: "file",
                    help: .init(abstract: "The record of names that is read and written (default: Tests/Fixtures/record.json).")
                )
                Command::Command.Option(
                    \.output,
                    name: .long(.literal("output")),
                    placeholder: "folder",
                    help: .init(
                        abstract: "The folder of the package's targets; each gets a Generated folder (default: Sources)."
                    )
                )
                Command::Command.Option(
                    \.counts,
                    name: .long(.literal("counts")),
                    placeholder: "folder",
                    help: .init(
                        abstract: "The folder of the counted calls, which gets what each route allocates (default: Tests/Allocations)."
                    )
                )
                Command::Command.Option(
                    \.documentation,
                    name: .long(.literal("documentation")),
                    placeholder: "file",
                    help: .init(
                        abstract: "The file that gets the vendor's words on its GraphQL schema, directives included (default: Tests/Fixtures/graphql.md)."
                    )
                )
            }
        }

        public mutating func run() async throws(OpenAPI.Generator.Command.Error) {
            let earlier = try earlier()
            var generator = try places.generator()
            generator.record = earlier ?? generator.record
            let output = try generator.written()
            let namespace = generator.profile.namespace
            let modules = output.modules()
            let folders = modules.map { "\(self.output)/\($0.name)/Generated" }
            var old: [File] = []
            for folder in folders { old += try OpenAPI.Generator.Command.Places.files(in: folder) }
            if let earlier {
                let changes = output.record.changes(since: earlier)
                guard changes.isEmpty else { throw .changes(changes, record: record) }
            } else if !old.isEmpty {
                throw .occupied(self.output, record: record)
            }
            if let replaced = try places.placeheld() { try Self.write(replaced, to: places.description) }
            try Self.write(modules, of: namespace, to: self.output, over: old)
            var counted: [File] = []
            for module in modules { counted += try OpenAPI.Generator.Command.Places.files(in: "\(counts)/\(module.name)/Generated") }
            try Self.write(OpenAPI.Generator.Output.counted(modules), of: namespace, to: counts, over: counted)
            if let text = output.documentation { try Self.write(text, to: documentation) }
            try save(output.record)
            print("\(output.record.operations.count) calls and \(output.record.types.count) types in \(modules.lazy.flatMap(\.files).count) files")
            for gap in output.gaps { print(gap) }
            for operation in output.doubtful {
                print("a name to look at: \(operation) is get, but its reply looks like a list: name it list in the profile, or keep it")
            }
            for (operation, reason) in output.unread { print("left out: \(operation), since \(reason)") }
            for (operation, reason) in output.left { print("left out of the arguments: \(operation), since \(reason)") }
        }

        private func earlier() throws(OpenAPI.Generator.Command.Error) -> OpenAPI.Generator.Record? {
            guard try OpenAPI.Generator.Command.Places.exists(record) else { return nil }
            return try OpenAPI.Generator.Command.Places.read(record) { value throws(OpenAPI.Error) in
                try OpenAPI.Generator.Record(value)
            }
        }

        private func save(_ names: OpenAPI.Generator.Record) throws(OpenAPI.Generator.Command.Error) {
            let options = IETF.RFC.`8259`.Encode.Options(prettyPrint: true, sortKeys: true)
            let text = String(decoding: IETF.RFC.`8259`.Encode.encode(names.value, options: options), as: UTF8.self)
            try Self.write(text + "\n", to: record)
        }

        private static func write(_ text: String, to path: String) throws(OpenAPI.Generator.Command.Error) {
            do {
                try File(try File.Path(path)).write.atomic(text)
            } catch {
                throw .file(path, error)
            }
        }

        private static func write(
            _ modules: [OpenAPI.Generator.Output.Module],
            of namespace: String,
            to sources: String,
            over old: [File]
        ) throws(OpenAPI.Generator.Command.Error) {
            do {
                var stale: Set<File> = Set(old)
                for module in modules {
                    let folder = "\(sources)/\(module.name)/Generated"
                    try File.Directory(try File.Path(folder)).create.recursive()
                    for (name, text) in module.files {
                        let path = "\(folder)/\(namespace.filter { $0 != "`" }).\(name).swift"
                        let file = File(try File.Path(path))
                        stale.remove(file)
                        if try file.read.existing() != [Byte](utf8: text) { try file.write.atomic(text) }
                    }
                }
                for file in stale { try file.delete() }
            } catch {
                throw .file(sources, error)
            }
        }
    }
#endif
