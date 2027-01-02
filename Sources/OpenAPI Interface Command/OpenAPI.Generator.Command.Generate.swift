#if Command
    public import Command
    public import OpenAPI_Interface
    import File_System
    import Product_Macro

    extension OpenAPI.Generator.Command {

        @Memberwise
        public struct Generate: Sendable, Hashable, Command::Command.`Protocol` {

            public var places: Places = Places()

            public var record: String = "Tests/Fixtures/record.json"

            public var output: String = "Sources"

            public var counts: String = "Tests/Allocations"

            public var documentation: String = "Tests/Fixtures/graphql.md"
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
            try generate()
            for further in try further() { try further.generate() }
        }

        private func further() throws(OpenAPI.Generator.Command.Error) -> [Self] {
            guard places.description == nil,
                let folder = Self.folder(of: places.profile, named: "profile.json"),
                let records = Self.folder(of: record, named: "record.json")
            else { return [] }
            let names: [String]
            do {
                let directory = File.Directory(try File.Path(folder.isEmpty ? "." : folder))
                names = try directory.files().map { "\($0.name)" }.sorted()
            } catch {
                throw .file(folder, error)
            }
            var further: [Self] = []
            for name in names where name.hasPrefix("profile-") && name.hasSuffix(".json") {
                let profile = folder + name
                let stated = try OpenAPI.Generator.Command.Places.read(profile) { value throws(OpenAPI.Error) in
                    try OpenAPI.Generator.Profile(value)
                }
                guard stated.description != nil else { continue }
                var generate = self
                generate.places = OpenAPI.Generator.Command.Places(profile: profile)
                generate.record = records + "record-" + name.dropFirst("profile-".count)
                further.append(generate)
            }
            return further
        }

        private static func folder(of path: String, named name: String) -> String? {
            guard path == name || path.hasSuffix("/\(name)") else { return nil }
            return String(path.dropLast(name.count))
        }

        private func generate() throws(OpenAPI.Generator.Command.Error) {
            for (file, text) in try places.anonymized() { try Self.write(text, to: file) }
            let earlier = try earlier()
            var generator = try places.generator()
            generator.record = earlier ?? generator.record
            let output = try generator.written()
            let namespace = generator.profile.namespace
            let modules = output.modules()
            let isDropped = OpenAPI.Generator.Command.Manifest.dropped(beside: Set(modules.map(\.name)), contracts: output.module)
            let gone = try Self.folders(in: self.output, where: isDropped)
            let folders = (modules.map(\.name) + gone).map { "\(self.output)/\($0)/Generated" }
            var old: [File] = []
            for folder in folders { old += try OpenAPI.Generator.Command.Places.files(in: folder) }
            if let earlier {
                let changes = output.record.changes(since: earlier)
                guard changes.isEmpty else { throw .changes(changes, record: record) }
            } else if !old.isEmpty {
                throw .occupied(self.output, record: record)
            }
            if let replaced = try places.placeheld() { try Self.write(replaced.text, to: replaced.file) }
            try Self.write(modules, of: namespace, to: self.output, over: old)
            var counted: [File] = []
            let uncounted = try Self.folders(in: counts, where: isDropped)
            for name in modules.map(\.name) + uncounted { counted += try OpenAPI.Generator.Command.Places.files(in: "\(counts)/\(name)/Generated") }
            try Self.write(OpenAPI.Generator.Output.counted(modules), of: namespace, to: counts, over: counted)
            for name in gone { try Self.prune("\(self.output)/\(name)") }
            for name in uncounted { try Self.prune("\(counts)/\(name)") }
            if let text = output.documentation { try Self.write(text, to: documentation) }
            try save(output.record)
            print("\(output.record.operations.count) calls and \(output.record.types.count) types in \(modules.lazy.flatMap(\.files).count) files")
            for gap in output.gaps { print(gap) }
            for operation in output.doubtful {
                print("a name to look at: \(operation) is get, but its reply looks like a list: name it list in the profile, or keep it")
            }
            for (operation, reason) in output.unread { print("left out: \(operation), since \(reason)") }
            for (operation, reason) in output.left { print("left out of the arguments: \(operation), since \(reason)") }
            try fit(modules, contracts: output.module, removed: gone.map { "\(self.output)/\($0)" })
        }

        private func fit(
            _ modules: [OpenAPI.Generator.Output.Module],
            contracts: String,
            removed: [String]
        ) throws(OpenAPI.Generator.Command.Error) {
            let manifest: String
            do throws(File.Path.Error) {
                let parent = File.Directory(try File.Path(output)).parent
                manifest = parent.map { "\(String($0.path))/Package.swift" } ?? "Package.swift"
            } catch {
                throw .file(output, error)
            }
            guard try OpenAPI.Generator.Command.Places.exists(manifest) else { return }
            let bytes = try OpenAPI.Generator.Command.Places.contents(of: manifest).bytes
            let source = String(decoding: bytes.map(\.underlying), as: UTF8.self)
            let earlier = OpenAPI.Generator.Command.Manifest(source)
            let fitted = earlier.fitted(for: modules, contracts: contracts)
            let changes = fitted.changes(for: modules, contracts: contracts)
            if fitted.source != source {
                try Self.write(fitted.source, to: manifest)
                for change in earlier.changes(for: modules, contracts: contracts) where !changes.contains(change) {
                    print("done in \(manifest): \(change)")
                }
            }
            guard changes.isEmpty else { throw .manifest(changes, manifest: manifest, removed: removed) }
        }

        private static func folders(
            in parent: String,
            where isDropped: (String) -> Bool
        ) throws(OpenAPI.Generator.Command.Error) -> [String] {
            do {
                let directory = File.Directory(try File.Path(parent))
                guard File(directory.path).stat.isDirectory else { return [] }
                return try directory.directories().map { "\($0.name)" }.filter { isDropped($0) }.sorted()
            } catch {
                throw .file(parent, error)
            }
        }

        private static func prune(_ folder: String) throws(OpenAPI.Generator.Command.Error) {
            do {
                for path in ["\(folder)/Generated", folder] {
                    let directory = File.Directory(try File.Path(path))
                    guard File(directory.path).stat.isDirectory else { continue }
                    guard try directory.entries().isEmpty else { return }
                    try directory.delete.recursive()
                }
            } catch {
                throw .file(folder, error)
            }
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
                let prefix = namespace.filter { $0 != "`" }
                for module in modules {
                    let folder = "\(sources)/\(module.name)/Generated"
                    try File.Directory(try File.Path(folder)).create.recursive()
                    for (name, text) in module.files {
                        let path = "\(folder)/\(prefix).\(name).swift"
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
