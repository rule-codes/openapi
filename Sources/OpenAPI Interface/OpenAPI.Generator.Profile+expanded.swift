import IETF_RFC_8259
import JSON_Schema

extension OpenAPI.Generator.Profile {

    static func expanded(
        _ value: IETF.RFC.`8259`.Value,
        of root: IETF.RFC.`8259`.Value,
        within visited: Set<String> = []
    ) -> IETF.RFC.`8259`.Value {
        if let array = value.array {
            var elements = IETF.RFC.`8259`.Array()
            for element in array { elements.append(expanded(element, of: root, within: visited)) }
            return .array(elements)
        }
        guard let members = value.object else { return value }
        var object = IETF.RFC.`8259`.Object()
        var reference: String?
        if let text = members["$ref"]?.string, !visited.contains(text), let target = part(of: root, at: text),
            let held = expanded(target, of: root, within: visited.union([text])).object
        {
            object = held
            reference = text
        }
        for member in members where reference == nil || member.key != "$ref" {
            object[member.key] = expanded(member.value, of: root, within: visited)
        }
        return .object(object)
    }

    private static func part(of root: IETF.RFC.`8259`.Value, at reference: String) -> IETF.RFC.`8259`.Value? {
        guard reference.hasPrefix("#/components/"), let location = JSON_Schema.Location(String(reference.dropFirst())), location.tokens.count > 3
        else { return nil }
        var value = root
        for token in location.tokens {
            if let array = value.array {
                guard let element = array.enumerated().first(where: { String($0.offset) == token })?.element else { return nil }
                value = element
            } else {
                guard let member = value.object?[token] else { return nil }
                value = member
            }
        }
        return value
    }
}
