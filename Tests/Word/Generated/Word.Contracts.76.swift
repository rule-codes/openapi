#if Compiled
    public import Word_Types

    extension Word.Path {
        public struct Flow: Swift.Sendable {
            package let contract: WordContracts.API
            package let flowId: Word.FlowIdForm
        }
    }

    extension Word.Path {
        public func flow(_ flowId: Word.FlowIdForm) -> Word.Path.Flow { .init(contract: contract, flowId: flowId) }
    }

    extension Word.Path.Flow {
        public func get() async throws(Word.Failure) -> Swift.String { try await self.contract.flows.get(flowId: self.flowId) }
    }
#endif
