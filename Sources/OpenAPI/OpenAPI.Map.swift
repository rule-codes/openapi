extension OpenAPI {

    public struct Map<Element: Sendable & Hashable>: Sendable, Hashable {

        public private(set) var names: [String]

        private var elements: [String: Element]

        public init() {
            names = []
            elements = [:]
        }
    }
}

extension OpenAPI.Map {

    public subscript(_ name: String) -> Element? {
        get { elements[name] }
        set {
            guard let newValue else {
                remove(name)
                return
            }
            if elements.updateValue(newValue, forKey: name) == nil { names.append(name) }
        }
    }

    @discardableResult
    public mutating func remove(_ name: String) -> Element? {
        guard let element = elements.removeValue(forKey: name) else { return nil }
        names.removeAll { $0 == name }
        return element
    }
}

extension OpenAPI.Map: Swift::Sequence {

    public func makeIterator() -> some Swift::IteratorProtocol<(name: String, element: Element)> {
        names.lazy.compactMap { name in elements[name].map { (name: name, element: $0) } }.makeIterator()
    }

    public var count: Int { names.count }

    public var isEmpty: Bool { names.isEmpty }
}

extension OpenAPI.Map: Swift::ExpressibleByDictionaryLiteral {

    public init(dictionaryLiteral elements: (String, Element)...) {
        self.init()
        for (name, element) in elements { self[name] = element }
    }
}

extension OpenAPI.Map: OpenAPI.Node where Element: OpenAPI.Node {

    init(_ value: IETF.RFC.`8259`.Value, at location: JSON_Schema.Location) throws(OpenAPI.Error) {
        guard case .object(let object) = value else { throw .unexpected(value, at: location) }
        self.init()
        for member in object {
            self[member.key] = try Element(member.value, at: location.appending(member.key))
        }
    }

    var json: IETF.RFC.`8259`.Value {
        .object(IETF.RFC.`8259`.Object(map { (key: $0.name, value: $0.element.json) }))
    }
}
