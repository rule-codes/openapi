#if Command
    public import Command
    public import OpenAPI_Interface
    import File_System

    extension OpenAPI.Generator.Command {

        public struct Generate: Sendable, Hashable, Command::Command.`Protocol` {

            public var places: Places

            public var record: String

            public var output: String

            public init(
                places: Places = Places(),
                record: String = "Tests/Fixtures/record.json",
                output: String = ""
            ) {
                self.places = places
                self.record = record
                self.output = output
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
                        abstract: "The folder that holds the generated files and nothing else (default: Sources/<namespace>/Generated)."
                    )
                )
            }
        }

        public mutating func run() async throws(OpenAPI.Generator.Command.Error) {
            let generator = try places.generator()
            let output = try generator.written()
            let namespace = generator.profile.namespace
            let folder = self.output.isEmpty ? "Sources/\(namespace)/Generated" : self.output
            let old = try OpenAPI.Generator.Command.Places.files(in: folder)
            if let earlier = try earlier() {
                let changes = output.record.changes(since: earlier)
                guard changes.isEmpty else { throw .changes(changes, record: record) }
            } else if !old.isEmpty {
                throw .occupied(folder, record: record)
            }
            try Self.write(output, of: namespace, to: folder, over: old)
            try save(output.record)
            print("\(output.record.operations.count) operations and \(output.record.types.count) types in \(output.files.count) files")
            for gap in output.gaps { print(gap) }
        }

        private func earlier() throws(OpenAPI.Generator.Command.Error) -> OpenAPI.Generator.Record? {
            let exists: Bool
            do throws(File.Path.Error) {
                exists = File(try File.Path(record)).stat.exists
            } catch {
                throw .file(record, error)
            }
            guard exists else { return nil }
            return try OpenAPI.Generator.Command.Places.read(record) { value throws(OpenAPI.Error) in
                try OpenAPI.Generator.Record(value)
            }
        }

        private func save(_ names: OpenAPI.Generator.Record) throws(OpenAPI.Generator.Command.Error) {
            let options = IETF.RFC.`8259`.Encode.Options(prettyPrint: true, sortKeys: true)
            let text = String(decoding: IETF.RFC.`8259`.Encode.encode(names.value, options: options), as: UTF8.self)
            do {
                try File(try File.Path(record)).write.atomic(text + "\n")
            } catch {
                throw .file(record, error)
            }
        }

        private static func write(
            _ output: OpenAPI.Generator.Output,
            of namespace: String,
            to folder: String,
            over old: [File]
        ) throws(OpenAPI.Generator.Command.Error) {
            do {
                try File.Directory(try File.Path(folder)).create.recursive()
                var stale: Set<File> = Set(old)
                for (name, text) in output.files {
                    let path = "\(folder)/\(namespace).\(name).swift"
                    let file = File(try File.Path(path))
                    stale.remove(file)
                    if try file.read.existing() != [Byte](utf8: text) { try file.write.atomic(text) }
                }
                for file in stale { try file.delete() }
            } catch {
                throw .file(folder, error)
            }
        }
    }
#endif
