#if Command
    public import OpenAPI_Interface

    extension OpenAPI.Generator.Command {

        public enum Error: Swift.Error {

            case file(String, any Swift.Error)

            case read(String, OpenAPI.Error)

            case generator(OpenAPI.Generator.Error)

            case changes([OpenAPI.Generator.Record.Change], record: String)

            case occupied(String, record: String)

            case trait(String, for: String)

            case incomplete(OpenAPI.Generator.Coverage)

            case manifest([String], manifest: String, removed: [String])
        }
    }

    extension OpenAPI.Generator.Command.Error: CustomStringConvertible {

        public var description: String {
            switch self {
            case .file(let path, let error): "\(path): \(error)"
            case .read(let path, let error): "\(path): \(error)"
            case .generator(.description(let error)): "the description cannot be generated: \(error)"

            case .generator(.profile(let refusals)):
                "the profile does not fit the description:\n" + refusals.map(\.description).joined(separator: "\n")

            case .changes(let changes, let record):
                "nothing is written, because names in use would change:\n" + changes.map(\.description).joined(separator: "\n")
                    + "\nKeep a name with an entry in the profile, or give it up by taking its entry out of \(record)."

            case .occupied(let output, let record):
                "nothing is written, because \(output) holds Swift files and \(record) does not exist: the generator deletes what "
                    + "it does not write there, so it needs a folder of its own"

            case .trait(let trait, let file): "\(file) is read with the trait \(trait) of openapi, which this package does not name"

            case .manifest(let changes, let manifest, let removed):
                "the Swift files are written, and the package does not build until \(manifest) is changed:\n"
                    + changes.joined(separator: "\n")
                    + (removed.isEmpty ? "" : "\nFolders removed, since they are no longer written: \(removed.joined(separator: ", "))")

            case .incomplete(let coverage):
                "the package does not cover the description:\n\(coverage)"
            }
        }
    }
#endif
