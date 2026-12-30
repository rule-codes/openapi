#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    import IETF_RFC_9110
    public import Interface
    public import JSON
    public import JSON_Macros
    public import Shop_Types

    extension ShopContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Members: Members.Interface, Sendable {
            public protocol Interface {
                func get(memberId: String) async throws(Shop.Failure) -> Shop.Member
                func update(memberId: String, _ request: ShopContracts.API.Members.Request.Update) async throws(Shop.Failure) -> Shop.Member
            }
        }
    }

    extension ShopContracts.API.Members: HTTP.Interface {}

    extension ShopContracts.API.Members.Get: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .get
            "v1/members"
            \.memberId
        }
    }

    extension ShopContracts.API.Members.Update: HTTP.Operation {
        @HTTP.Route<Input>.Builder
        public static var route: HTTP.Route<Input> {
            .patch
            "v1/members"
            \.memberId
            HTTP.Body.json(ShopContracts.API.Members.Request.Update.self, type: "application", subtype: "merge-patch+json")
        }
    }

    extension ShopContracts.API.Members {
        public enum Request {}
    }

    extension ShopContracts.API.Members.Request {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Update: Hashable, Sendable, JSON.Coded {
            public var revision: Int64
            public var keeper: JSON.Change<String>
            public var name: String?
            public var nickname: JSON.Change<String>
            public var tags: JSON.Change<[String]>
            public var address: JSON.Change<Shop.AddressPatch>
            public var limits: [String: Int64?]?
            public var notes: [Shop.Address]?

            public init(
                revision: Int64,
                keeper: JSON.Change<String>,
                name: String? = nil,
                nickname: JSON.Change<String> = .kept,
                tags: JSON.Change<[String]> = .kept,
                address: JSON.Change<Shop.AddressPatch> = .kept,
                limits: [String: Int64?]? = nil,
                notes: [Shop.Address]? = nil
            ) {
                self.revision = revision
                self.keeper = keeper
                self.name = name
                self.nickname = nickname
                self.tags = tags
                self.address = address
                self.limits = limits
                self.notes = notes
            }
        }
    }
#endif
