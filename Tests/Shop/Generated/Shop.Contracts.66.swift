#if Compiled
    public import JSON
    public import Shop_Types

    extension Shop.Path {
        public struct Member: Sendable {
            package let contract: ShopContracts.API
            package let memberId: String
        }
    }

    extension Shop.Path {
        public func member(_ memberId: String) -> Shop.Path.Member { .init(contract: contract, memberId: memberId) }
    }

    extension Shop.Path.Member {
        public func get() async throws(Shop.Failure) -> Shop.Member { try await self.contract.members.get(memberId: self.memberId) }

        public func update(
            revision: Int64,
            keeper: JSON.Change<String>,
            name: String? = nil,
            nickname: JSON.Change<String> = .kept,
            tags: JSON.Change<[String]> = .kept,
            address: JSON.Change<Shop.AddressPatch> = .kept,
            limits: [String: Int64?]? = nil,
            notes: [Shop.Address]? = nil
        ) async throws(Shop.Failure) -> Shop.Member {
            try await self.contract.members.update(
                memberId: self.memberId,
                ShopContracts.API.Members.Request.Update(revision: revision, keeper: keeper, name: name, nickname: nickname, tags: tags, address: address, limits: limits, notes: notes)
            )
        }
    }
#endif
