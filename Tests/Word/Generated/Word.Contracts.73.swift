#if Compiled
    public import Word_Types

    extension Word.Path.Points {
        public struct Item: Swift.Sendable {
            package let contract: WordContracts.API
            package let id: Word.PointIdForm
        }
    }

    extension Word.Path.Points {
        public func callAsFunction(_ id: Word.PointIdForm) -> Word.Path.Points.Item { .init(contract: contract, id: id) }
    }

    extension Word.Path.Points.Item {
        public func get(_ query: WordContracts.API.Points.Request.GetQuery, _ headers: WordContracts.API.Points.Request.GetHeaders) async throws(Word.Failure) -> Word.PointId {
            try await self.contract.points.get(id: self.id, query, headers)
        }
    }
#endif
