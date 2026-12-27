#if Compiled
    public import Byte
    public import Shop_Types

    extension Shop.Path {
        public struct Imports: Sendable {
            package let contract: ShopContracts.API
        }
    }

    extension Shop.Path {
        public var imports: Shop.Path.Imports { .init(contract: contract) }
    }

    extension Shop.Path.Imports {
        public func create(_ query: ShopContracts.API.Imports.Request.CreateQuery, _ request: [ShopContracts.API.Imports.Request.CreateBody]) async throws(Shop.Failure) {
            try await self.contract.imports.create(query, request)
        }

        public func createNDJSON(_ query: ShopContracts.API.Imports.Request.CreateNDJSONQuery, _ request: [Byte]) async throws(Shop.Failure) {
            try await self.contract.imports.createNDJSON(query, request)
        }

        public func createMultipart(_ query: ShopContracts.API.Imports.Request.CreateMultipartQuery, _ request: ShopContracts.API.Imports.Request.CreateMultipart) async throws(Shop.Failure) {
            try await self.contract.imports.createMultipart(query, request)
        }

        public func createCSV(_ query: ShopContracts.API.Imports.Request.CreateCSVQuery, _ request: [Byte]) async throws(Shop.Failure) { try await self.contract.imports.createCSV(query, request) }
    }
#endif
