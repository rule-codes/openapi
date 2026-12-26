#if Compiled
    public import Word_Types

    extension Word.Path {
        public struct Elements: Swift.Sendable {
            package let contract: WordContracts.API
        }
    }

    extension Word.Path {
        public var elements: Word.Path.Elements { .init(contract: contract) }
    }

    extension Word.Path.Elements {
        public func create(
            self _self: Swift.String? = nil,
            init: Swift.Int64? = nil,
            string: WordContracts.API.Elements.Request.Create.String? = nil,
            child: Word.Element? = nil,
            any: WordContracts.API.Elements.Request.Create.`Any`? = nil
        ) async throws(Word.Failure) -> Word.Element {
            try await self.contract.elements.create(WordContracts.API.Elements.Request.Create(self: _self, init: `init`, string: string, child: child, any: any))
        }
    }
#endif
