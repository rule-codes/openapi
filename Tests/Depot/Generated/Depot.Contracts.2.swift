#if Compiled
    public import Depot_Types

    extension Depot {
        public struct Path: Sendable {
            package let contract: DepotContracts.API

            public init(_ api: DepotContracts.API) { contract = api }
        }
    }

    extension Depot.Path {
        public func addItem(_ headers: DepotContracts.API.Request.AddItemHeaders, _ request: DepotContracts.API.Request.AddItem) async throws(Depot.Failure) -> Depot.AddItemResponseType {
            try await self.contract.addItem(headers, request)
        }

        public func findItems(_ headers: DepotContracts.API.Request.FindItemsHeaders, _ request: DepotContracts.API.Request.FindItems) async throws(Depot.Failure) -> Depot.FindItemsResponse {
            try await self.contract.findItems(headers, request)
        }

        public func ping(_ headers: DepotContracts.API.Request.PingHeaders, _ request: DepotContracts.API.Request.Ping) async throws(Depot.Failure) { try await self.contract.ping(headers, request) }

        public func notify(_ headers: DepotContracts.API.Request.NotifyHeaders, _ request: DepotContracts.API.Request.Notify) async throws(Depot.Failure) {
            try await self.contract.notify(headers, request)
        }
    }
#endif
