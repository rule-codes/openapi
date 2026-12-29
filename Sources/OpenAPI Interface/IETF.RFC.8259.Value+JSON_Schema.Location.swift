extension IETF.RFC.`8259`.Value {

    func value(at tokens: ArraySlice<String>) -> Self? {
        guard let token = tokens.first else { return self }
        let rest = tokens.dropFirst()
        if case .object(let object) = self { return object[token]?.value(at: rest) }
        return array?.enumerated().first { String($0.offset) == token }?.element.value(at: rest)
    }

    func setting(_ new: Self, at tokens: ArraySlice<String>) -> Self {
        guard let token = tokens.first else { return new }
        let rest = tokens.dropFirst()
        if case .object(var object) = self, let held = object[token] {
            object[token] = held.setting(new, at: rest)
            return .object(object)
        }
        guard case .array(let array) = self else { return self }
        return .array(
            IETF.RFC.`8259`.Array(array.enumerated().map { String($0.offset) == token ? $0.element.setting(new, at: rest) : $0.element })
        )
    }

    func differences(from other: Self, at location: JSON_Schema.Location) -> [JSON_Schema.Location] {
        guard self != other else { return [] }
        if case .object(let object) = self, case .object(let others) = other, object.keys == others.keys {
            return zip(object, others).flatMap { member, old in
                member.value.differences(from: old.value, at: location.appending(member.key))
            }
        }
        if case .array(let array) = self, case .array(let others) = other, array.count == others.count {
            return zip(array, others).enumerated().flatMap { index, pair in
                pair.0.differences(from: pair.1, at: location.appending(String(index)))
            }
        }
        return [location]
    }
}
