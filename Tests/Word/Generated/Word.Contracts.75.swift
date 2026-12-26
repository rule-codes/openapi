#if Compiled
    public import Word_Types

    extension Word.Path {
        public struct SelfStep: Swift.Sendable {
            package let contract: WordContracts.API
            package let `self`: Swift.String
        }
    }

    extension Word.Path {
        public func `self`(_ _self: Swift.String) -> Word.Path.SelfStep { .init(contract: contract, self: _self) }
    }

    extension Word.Path.SelfStep {
        public func `self`(self _self: Swift.String, error: WordContracts.API.On.RequestValues.SelfValue.Error? = nil) async throws(Word.Failure) -> Word.SelfValue {
            try await self.contract.on.selfValue(self: self.`self`, WordContracts.API.On.RequestValues.SelfValue(self: _self, error: error))
        }

        public func `init`(self _self: Swift.String, error: WordContracts.API.On.RequestValues.Init.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.`init`(self: self.`self`, WordContracts.API.On.RequestValues.Init(self: _self, error: error))
        }

        public func `default`(self _self: Swift.String, error: WordContracts.API.On.RequestValues.Default.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.`default`(self: self.`self`, WordContracts.API.On.RequestValues.Default(self: _self, error: error))
        }

        public func type(self _self: Swift.String, error: WordContracts.API.On.RequestValues.TypeValue.Error? = nil) async throws(Word.Failure) -> Word.TypeValue {
            try await self.contract.on.typeValue(self: self.`self`, WordContracts.API.On.RequestValues.TypeValue(self: _self, error: error))
        }

        public func `protocol`(self _self: Swift.String, error: WordContracts.API.On.RequestValues.ProtocolValue.Error? = nil) async throws(Word.Failure) -> Word.ProtocolValue {
            try await self.contract.on.protocolValue(self: self.`self`, WordContracts.API.On.RequestValues.ProtocolValue(self: _self, error: error))
        }

        public func swift(self _self: Swift.String, error: WordContracts.API.On.RequestValues.SwiftValue.Error? = nil) async throws(Word.Failure) -> Word.SwiftValue {
            try await self.contract.on.swiftValue(self: self.`self`, WordContracts.API.On.RequestValues.SwiftValue(self: _self, error: error))
        }

        public func interface(self _self: Swift.String, error: WordContracts.API.On.RequestValues.InterfaceValue.Error? = nil) async throws(Word.Failure) -> Word.Interface {
            try await self.contract.on.interfaceValue(self: self.`self`, WordContracts.API.On.RequestValues.InterfaceValue(self: _self, error: error))
        }

        public func any(self _self: Swift.String, error: WordContracts.API.On.RequestValues.AnyValue.Error? = nil) async throws(Word.Failure) -> Word.`Any` {
            try await self.contract.on.anyValue(self: self.`self`, WordContracts.API.On.RequestValues.AnyValue(self: _self, error: error))
        }

        public func string(self _self: Swift.String, error: WordContracts.API.On.RequestValues.String.Error? = nil) async throws(Word.Failure) -> Word.String {
            try await self.contract.on.string(self: self.`self`, WordContracts.API.On.RequestValues.String(self: _self, error: error))
        }

        public func error(self _self: Swift.String, error: WordContracts.API.On.RequestValues.Error.ErrorValue? = nil) async throws(Word.Failure) -> Word.Error {
            try await self.contract.on.error(self: self.`self`, WordContracts.API.On.RequestValues.Error(self: _self, error: error))
        }

        public func call(self _self: Swift.String, error: WordContracts.API.On.RequestValues.CallValue.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.callValue(self: self.`self`, WordContracts.API.On.RequestValues.CallValue(self: _self, error: error))
        }

        public func coproduct(self _self: Swift.String, error: WordContracts.API.On.RequestValues.CoproductValue.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.coproductValue(self: self.`self`, WordContracts.API.On.RequestValues.CoproductValue(self: _self, error: error))
        }

        public func embed(self _self: Swift.String, error: WordContracts.API.On.RequestValues.EmbedValue.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.embedValue(self: self.`self`, WordContracts.API.On.RequestValues.EmbedValue(self: _self, error: error))
        }

        public func embedding(self _self: Swift.String, error: WordContracts.API.On.RequestValues.EmbeddingValue.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.embeddingValue(self: self.`self`, WordContracts.API.On.RequestValues.EmbeddingValue(self: _self, error: error))
        }

        public func model(self _self: Swift.String, error: WordContracts.API.On.RequestValues.ModelValue.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.modelValue(self: self.`self`, WordContracts.API.On.RequestValues.ModelValue(self: _self, error: error))
        }

        public func product(self _self: Swift.String, error: WordContracts.API.On.RequestValues.ProductValue.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.productValue(self: self.`self`, WordContracts.API.On.RequestValues.ProductValue(self: _self, error: error))
        }

        public func structure(self _self: Swift.String, error: WordContracts.API.On.RequestValues.StructureValue.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.structureValue(self: self.`self`, WordContracts.API.On.RequestValues.StructureValue(self: _self, error: error))
        }

        public func cases(self _self: Swift.String, error: WordContracts.API.On.RequestValues.CasesValue.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.casesValue(self: self.`self`, WordContracts.API.On.RequestValues.CasesValue(self: _self, error: error))
        }

        public func folds(self _self: Swift.String, error: WordContracts.API.On.RequestValues.FoldsValue.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.foldsValue(self: self.`self`, WordContracts.API.On.RequestValues.FoldsValue(self: _self, error: error))
        }

        public func prisms(self _self: Swift.String, error: WordContracts.API.On.RequestValues.PrismsValue.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.prismsValue(self: self.`self`, WordContracts.API.On.RequestValues.PrismsValue(self: _self, error: error))
        }

        public func input(self _self: Swift.String, error: WordContracts.API.On.RequestValues.Input.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.input(self: self.`self`, WordContracts.API.On.RequestValues.Input(self: _self, error: error))
        }

        public func output(self _self: Swift.String, error: WordContracts.API.On.RequestValues.Output.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.output(self: self.`self`, WordContracts.API.On.RequestValues.Output(self: _self, error: error))
        }

        public func request(self _self: Swift.String, error: WordContracts.API.On.RequestValues.Request.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.request(self: self.`self`, WordContracts.API.On.RequestValues.Request(self: _self, error: error))
        }

        public func reply(self _self: Swift.String, error: WordContracts.API.On.RequestValues.Reply.Error? = nil) async throws(Word.Failure) -> Word.Record {
            try await self.contract.on.reply(self: self.`self`, WordContracts.API.On.RequestValues.Reply(self: _self, error: error))
        }
    }
#endif
