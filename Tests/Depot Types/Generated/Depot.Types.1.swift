#if Compiled
    public import W3C_SOAP

    extension Depot {
        public typealias Fault = W3C.SOAP.Fault<Depot.FaultDetail>
    }
#endif
