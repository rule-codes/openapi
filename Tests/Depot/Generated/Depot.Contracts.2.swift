#if Compiled
    public import Coder
    public import Depot_Types
    public import GS1_General_Specifications_Standard

    extension Depot {
        public struct Path: Sendable {
            package let contract: DepotContracts.API

            public init(_ api: DepotContracts.API) { contract = api }
        }
    }

    extension Depot.Path {
        public func addItem(body: Depot.AddItemRequestType, xDepotSite: String, credentials: Depot.Credentials? = nil) async throws(Depot.Failure) -> Depot.AddItemResponseType {
            try await self.contract.addItem(DepotContracts.API.Request.AddItemHeaders(xDepotSite: xDepotSite), DepotContracts.API.Request.AddItem(body: body, credentials: credentials))
        }

        public func findItems(
            xDepotSite: String,
            barcode: Coder::Coder.Text<GS1.GeneralSpecificationsStandard.GTIN>? = nil,
            words: String? = nil,
            page: Int32? = nil,
            size: Int32? = nil
        ) async throws(Depot.Failure) -> Depot.FindItemsResponse {
            try await self.contract.findItems(
                DepotContracts.API.Request.FindItemsHeaders(xDepotSite: xDepotSite),
                DepotContracts.API.Request.FindItems(barcode: barcode, words: words, page: page, size: size)
            )
        }

        public func ping(xDepotSite: String) async throws(Depot.Failure) {
            try await self.contract.ping(DepotContracts.API.Request.PingHeaders(xDepotSite: xDepotSite), DepotContracts.API.Request.Ping())
        }

        public func notify(xDepotSite: String) async throws(Depot.Failure) {
            try await self.contract.notify(DepotContracts.API.Request.NotifyHeaders(xDepotSite: xDepotSite), DepotContracts.API.Request.Notify())
        }
    }
#endif
