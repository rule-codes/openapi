#if Compiled
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Multipart
    public import Word_Types

    extension Word.Path {
        public struct Files: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path {
        public var files: Word.Path.Files { .init(contract: contract) }
    }

    extension Word.Path.Files {
        public func create(self _self: HTTP::HTTP.Body.Multipart.File, init: Swift.String, default: Swift.String? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.files.create(WordContracts.API.Files.Request.Create(self: _self, init: `init`, default: `default`))
        }
    }
#endif
