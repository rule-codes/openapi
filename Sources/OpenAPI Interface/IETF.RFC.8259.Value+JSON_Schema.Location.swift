extension IETF.RFC.`8259`.Value {

    func value(at tokens: ArraySlice<String>) -> Self? {
        guard let token = tokens.first else { return self }
        let rest = tokens.dropFirst()
        if case .object(let object) = self { return object[token]?.value(at: rest) }
        if case .array(let array) = self, let index = Int(token), array.indices.contains(index) {
            return array[index].value(at: rest)
        }
        return nil
    }

    func setting(_ new: Self, at tokens: ArraySlice<String>) -> Self {
        guard let token = tokens.first else { return new }
        let rest = tokens.dropFirst()
        if case .object(var object) = self, let held = object[token] {
            object[token] = held.setting(new, at: rest)
            return .object(object)
        }
        if case .array(var array) = self, let index = Int(token), array.indices.contains(index) {
            array[index] = array[index].setting(new, at: rest)
            return .array(array)
        }
        return self
    }

    func differences(from other: Self, at location: JSON_Schema.Location) -> [JSON_Schema.Location] {
        guard self != other else { return [] }
        if case .object(let object) = self, case .object(let others) = other, object.keys == others.keys {
            return zip(object, others).flatMap { member, old in
                member.value.differences(from: old.value, at: location.appending(member.key))
            }
        }
        if case .array(let array) = self, case .array(let others) = other, array.count == others.count {
            return array.indices.flatMap { index in
                array[index].differences(from: others[index], at: location.appending(String(index)))
            }
        }
        return [location]
    }
}
