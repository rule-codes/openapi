#if Command
    import Command
    public import OpenAPI_Interface
    import File_System
    import GraphQL
    import IETF_RFC_8259_YAML

    extension OpenAPI.Generator.Command {

        public struct Places: Sendable, Hashable {

            public var description: String

            public var profile: String

            public init(
                description: String = "Tests/Fixtures/openapi.json",
                profile: String = "Tests/Fixtures/profile.json"
            ) {
                self.description = description
                self.profile = profile
            }
        }
    }

    extension OpenAPI.Generator.Command.Places {

        static var schema: Command::Command.Schema.Definition<Self> {
            .init {
                Command::Command.Option(
                    \.description,
                    name: .long(.literal("description")),
                    placeholder: "file",
                    help: .init(
                        abstract:
                            "The vendor's description, OpenAPI 3.0 or 3.1 or Swagger 2.0, in JSON or YAML (default: Tests/Fixtures/openapi.json). It may be absent where the profile names a GraphQL schema."
                    )
                )
                Command::Command.Option(
                    \.profile,
                    name: .long(.literal("profile")),
                    placeholder: "file",
                    help: .init(abstract: "The profile, in JSON (default: Tests/Fixtures/profile.json).")
                )
            }
        }

        func generator() throws(OpenAPI.Generator.Command.Error) -> OpenAPI.Generator {
            let profile = try Self.read(profile) { value throws(OpenAPI.Error) in try OpenAPI.Generator.Profile(value) }
            var others: [IETF.RFC.`8259`.Value] = []
            for path in profile.also {
                others.append(try Self.read(path) { value throws(OpenAPI.Error) in value })
            }
            let make = { (value: IETF.RFC.`8259`.Value) throws(OpenAPI.Error) in
                try OpenAPI.Document(try profile.description(value, with: others))
            }
            guard let queries = profile.queries else {
                return OpenAPI.Generator(try Self.read(description, as: make), profile: profile)
            }
            let schema = try Self.schema(queries.schema)
            guard try !Self.exists(description) else {
                return OpenAPI.Generator(try Self.read(description, as: make), profile: profile, schema: schema)
            }
            let document: OpenAPI.Document
            do throws(OpenAPI.Error) {
                document = try make(["openapi": "3.1.0", "info": ["title": .string(profile.namespace), "version": ""], "paths": .object([:])])
            } catch {
                throw .read(description, error)
            }
            return OpenAPI.Generator(document, profile: profile, schema: schema)
        }

        func placeheld() throws(OpenAPI.Generator.Command.Error) -> String? {
            let profile = try Self.read(profile) { value throws(OpenAPI.Error) in try OpenAPI.Generator.Profile(value) }
            guard !profile.placeholders.isEmpty else { return nil }
            var others: [IETF.RFC.`8259`.Value] = []
            for path in profile.also {
                others.append(try Self.read(path) { value throws(OpenAPI.Error) in value })
            }
            let (bytes, isYAML) = try Self.contents(of: description)
            let text = String(decoding: bytes.map(\.underlying), as: UTF8.self)
            let replaced: String
            do throws(OpenAPI.Generator.Error) {
                replaced = try profile.placeholding(text, with: others) { text in
                    do throws(OpenAPI.Generator.Command.Error) {
                        return try Self.value([Byte](utf8: text), isYAML: isYAML, of: description)
                    } catch {
                        return nil
                    }
                }
            } catch {
                throw .generator(error)
            }
            return replaced == text ? nil : replaced
        }

        static func exists(_ path: String) throws(OpenAPI.Generator.Command.Error) -> Bool {
            do throws(File.Path.Error) {
                return File(try File.Path(path)).stat.exists
            } catch {
                throw .file(path, error)
            }
        }

        private static func schema(_ path: String) throws(OpenAPI.Generator.Command.Error) -> GraphQL.Schema {
            let text = String(decoding: try contents(of: path).bytes.map(\.underlying), as: UTF8.self)
            do {
                return try GraphQL.Schema(try GraphQL.Document(text))
            } catch {
                throw .file(path, error)
            }
        }

        static func contents(of path: String) throws(OpenAPI.Generator.Command.Error) -> (bytes: [Byte], isYAML: Bool) {
            do {
                let file = File(try File.Path(path))
                return (try file.read.bytes(), file.extension == "yaml" || file.extension == "yml")
            } catch {
                throw .file(path, error)
            }
        }

        private static func value(
            _ bytes: [Byte],
            isYAML: Bool,
            of path: String
        ) throws(OpenAPI.Generator.Command.Error) -> IETF.RFC.`8259`.Value {
            do {
                return isYAML
                    ? try IETF.RFC.`8259`.Value(yaml: String(decoding: bytes.map(\.underlying), as: UTF8.self))
                    : try IETF.RFC.`8259`.Decode.parse(bytes)
            } catch {
                throw .file(path, error)
            }
        }

        static func read<Value>(
            _ path: String,
            as make: (IETF.RFC.`8259`.Value) throws(OpenAPI.Error) -> Value
        ) throws(OpenAPI.Generator.Command.Error) -> Value {
            let (bytes, isYAML) = try contents(of: path)
            let value = try Self.value(bytes, isYAML: isYAML, of: path)
            do throws(OpenAPI.Error) {
                return try make(value)
            } catch {
                throw .read(path, error)
            }
        }

        static func files(in folder: String) throws(OpenAPI.Generator.Command.Error) -> [File] {
            var files: [File] = []
            do {
                let directory = File.Directory(try File.Path(folder))
                guard File(directory.path).stat.isDirectory else { return [] }
                try directory.walk.files { file in
                    if file.extension == "swift" { files.append(file) }
                    return .continue
                }
            } catch {
                throw .file(folder, error)
            }
            return files
        }
    }

    extension OpenAPI.Generator {

        func written() throws(Command.Error) -> Output {
            do throws(Error) {
                return try output()
            } catch {
                throw .generator(error)
            }
        }
    }
#endif
