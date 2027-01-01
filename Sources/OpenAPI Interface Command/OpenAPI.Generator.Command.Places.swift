#if Command
    import Command
    public import OpenAPI_Interface
    import File_System
    import GraphQL
    import IETF_RFC_8259_YAML
    import Path
    #if WSDL
        import OpenAPI_WSDL
    #endif

    extension OpenAPI.Generator.Command {

        public struct Places: Sendable, Hashable {

            public var description: String?

            public var profile: String

            public init(
                description: String? = nil,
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
                            "The vendor's description, OpenAPI 3.0 or 3.1 or Swagger 2.0, in JSON or YAML (default: the profile's description, else Tests/Fixtures/openapi.json). It may be absent where the profile names a GraphQL schema (graphql) or a WSDL file (wsdl)."
                    ),
                    transform: { $0 }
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
            let described = try Self.described(by: profile.wsdl)
            if let described { for line in described.left { print(line) } }
            var others: [IETF.RFC.`8259`.Value] = []
            for path in profile.also {
                others.append(try Self.bundled(path, copies: profile.copies, renames: profile.renames))
            }
            let description = path(in: profile)
            let make = { (value: IETF.RFC.`8259`.Value) throws(OpenAPI.Error) in
                try OpenAPI.Document(try profile.description(value, with: others))
            }
            if let file = profile.wsdl?.file, let described {
                do throws(OpenAPI.Error) {
                    return OpenAPI.Generator(try make(described.value), profile: profile)
                } catch {
                    throw .read(file.string, error)
                }
            }
            guard let queries = profile.queries else {
                return OpenAPI.Generator(try Self.read(bundled: description, copies: profile.copies, renames: profile.renames, as: make), profile: profile)
            }
            let schema = try Self.schema(queries.schema)
            guard try !Self.exists(description) else {
                return OpenAPI.Generator(try Self.read(bundled: description, copies: profile.copies, renames: profile.renames, as: make), profile: profile, schema: schema)
            }
            let document: OpenAPI.Document
            do throws(OpenAPI.Error) {
                document = try make(["openapi": "3.1.0", "info": ["title": .string(profile.namespace), "version": ""], "paths": .object([:])])
            } catch {
                throw .read(description, error)
            }
            return OpenAPI.Generator(document, profile: profile, schema: schema)
        }

        func path(in profile: OpenAPI.Generator.Profile) -> String {
            description ?? profile.description?.string ?? "Tests/Fixtures/openapi.json"
        }

        private static func described(
            by service: OpenAPI.Generator.Profile.Service?
        ) throws(OpenAPI.Generator.Command.Error) -> (value: IETF.RFC.`8259`.Value, left: [String])? {
            guard let service else { return nil }
            #if WSDL
                let documents = try OpenAPI.WSDL.documents(
                    at: service.file,
                    reading: { path throws(OpenAPI.Generator.Command.Error) in try contents(of: path.string).bytes },
                    failing: { OpenAPI.Generator.Command.Error.file($0.string, $1) }
                )
                do throws(OpenAPI.WSDL.Error) {
                    let read = try OpenAPI.WSDL(
                        documents,
                        service: service.name,
                        port: service.port,
                        formats: service.formats,
                        parameters: service.parameters,
                        omitted: service.omitted
                    )
                    return (read.value, read.unread.map(\.description))
                } catch {
                    throw .file(service.file.string, error)
                }
            #else
                throw .trait("WSDL", for: service.file.string)
            #endif
        }

        func placeheld() throws(OpenAPI.Generator.Command.Error) -> (file: String, text: String)? {
            let profile = try Self.read(profile) { value throws(OpenAPI.Error) in try OpenAPI.Generator.Profile(value) }
            guard !profile.placeholders.isEmpty, profile.wsdl == nil else { return nil }
            var others: [IETF.RFC.`8259`.Value] = []
            for path in profile.also {
                others.append(try Self.read(path) { value throws(OpenAPI.Error) in value })
            }
            let description = path(in: profile)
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
            return replaced == text ? nil : (description, replaced)
        }

        func anonymized() throws(OpenAPI.Generator.Command.Error) -> [(file: String, text: String)] {
            let profile = try Self.read(profile) { value throws(OpenAPI.Error) in try OpenAPI.Generator.Profile(value) }
            guard profile.anonymized, profile.wsdl == nil else { return [] }
            var files: [(file: String, text: String)] = []
            var named = [path(in: profile)] + profile.also
            for (_, file) in profile.copies { named.append(file.string) }
            for file in named {
                guard try Self.exists(file) else { continue }
                let (bytes, isYAML) = try Self.contents(of: file)
                let described = try Self.value(bytes, isYAML: isYAML, of: file)
                let anonymized = IETF.RFC.`8259`.Value(anonymizing: described)
                guard anonymized != described else { continue }
                let options = IETF.RFC.`8259`.Encode.Options(prettyPrint: true)
                let encoded = IETF.RFC.`8259`.Encode.encode(anonymized, options: options)
                files.append((file, String(decoding: encoded, as: UTF8.self) + "\n"))
            }
            return files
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
                    : try IETF.RFC.`8259`.Decode.parse(Self.escaped(bytes))
            } catch {
                throw .file(path, error)
            }
        }

        private static func escaped(_ bytes: [Byte]) -> [Byte] {
            var result: [Byte] = []
            result.reserveCapacity(bytes.count)
            var quoted = false
            var escaping = false
            for byte in bytes {
                let code = byte.underlying
                if quoted, !escaping, code < 0x20 {
                    let digits = String(code, radix: 16)
                    result += "\\u\(String(repeating: "0", count: 4 - digits.count))\(digits)".utf8.map(Byte.init(bitPattern:))
                    continue
                }
                if quoted, !escaping, code == UInt8(ascii: "\\") {
                    escaping = true
                } else {
                    if code == UInt8(ascii: "\""), !escaping { quoted.toggle() }
                    escaping = false
                }
                result.append(byte)
            }
            return result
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

        private static func bundled(
            _ path: String,
            copies: OpenAPI.Map<Path>,
            renames: OpenAPI.Map<OpenAPI.Map<String>>
        ) throws(OpenAPI.Generator.Command.Error) -> IETF.RFC.`8259`.Value {
            let root: Path
            do throws(Path.Error) {
                root = try Path(validating: path)
            } catch {
                throw .file(path, error)
            }
            let value = try Self.read(path) { value throws(OpenAPI.Error) in value }
            var bundle = OpenAPI.Generator.Bundle(path: root, copies: copies, renames: renames)
            var wanted = OpenAPI.Generator.Bundle.references(of: value, at: root, copies: copies)
            while let next = wanted.popLast() {
                guard bundle.files[next] == nil, next != root, try Self.exists(next.string) else { continue }
                let file = try Self.read(next.string) { value throws(OpenAPI.Error) in value }
                bundle.files[next] = file
                wanted += OpenAPI.Generator.Bundle.references(of: file, at: next, copies: copies)
            }
            do throws(OpenAPI.Error) {
                return try bundle.joined(value)
            } catch {
                throw .read(path, error)
            }
        }

        private static func read<Value>(
            bundled path: String,
            copies: OpenAPI.Map<Path>,
            renames: OpenAPI.Map<OpenAPI.Map<String>>,
            as make: (IETF.RFC.`8259`.Value) throws(OpenAPI.Error) -> Value
        ) throws(OpenAPI.Generator.Command.Error) -> Value {
            let value = try Self.bundled(path, copies: copies, renames: renames)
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
