#if Compiled
    public import HTTP
    public import HTTP_Router_Interface
    public import Interface

    extension WordContracts.API {
        @Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
        public struct Areas: Areas.Interface, Swift.Sendable {
            public protocol Interface {
                var selfValue: WordContracts.API.Areas.SelfValue { get }
                var `init`: WordContracts.API.Areas.Init { get }
                var `default`: WordContracts.API.Areas.Default { get }
                var typeValue: WordContracts.API.Areas.TypeValue { get }
                var protocolValue: WordContracts.API.Areas.ProtocolValue { get }
                var swiftValue: WordContracts.API.Areas.SwiftValue { get }
                var interfaceValue: WordContracts.API.Areas.InterfaceValue { get }
                var any: WordContracts.API.Areas.`Any` { get }
                var string: WordContracts.API.Areas.String { get }
                var error: WordContracts.API.Areas.Error { get }
                var callValue: WordContracts.API.Areas.CallValue { get }
                var coproductValue: WordContracts.API.Areas.CoproductValue { get }
                var embedValue: WordContracts.API.Areas.EmbedValue { get }
                var embeddingValue: WordContracts.API.Areas.EmbeddingValue { get }
                var modelValue: WordContracts.API.Areas.ModelValue { get }
                var productValue: WordContracts.API.Areas.ProductValue { get }
                var structureValue: WordContracts.API.Areas.StructureValue { get }
                var casesValue: WordContracts.API.Areas.CasesValue { get }
                var foldsValue: WordContracts.API.Areas.FoldsValue { get }
                var prismsValue: WordContracts.API.Areas.PrismsValue { get }
                var input: WordContracts.API.Areas.Input { get }
                var output: WordContracts.API.Areas.Output { get }
                var request: WordContracts.API.Areas.Request { get }
                var reply: WordContracts.API.Areas.Reply { get }
            }
        }
    }

    extension WordContracts.API.Areas: HTTP::HTTP.Interface {}
#endif
