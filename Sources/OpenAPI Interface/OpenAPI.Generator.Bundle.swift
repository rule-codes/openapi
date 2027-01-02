public import IETF_RFC_8259
import JSON_Schema
public import OpenAPI
public import Path

extension OpenAPI.Generator {

    public struct Bundle: Sendable, Hashable {

        public var path: Path

        public var files: [Path: IETF.RFC.`8259`.Value]

        public var copies: OpenAPI.Map<Path>

        public var renames: OpenAPI.Map<OpenAPI.Map<String>>

        public init(
            path: Path,
            files: [Path: IETF.RFC.`8259`.Value] = [:],
            copies: OpenAPI.Map<Path> = [:],
            renames: OpenAPI.Map<OpenAPI.Map<String>> = [:]
        ) {
            self.path = path
            self.files = files
            self.copies = copies
            self.renames = renames
        }
    }
}

extension OpenAPI.Generator.Bundle {

    public static func references(
        of value: IETF.RFC.`8259`.Value,
        at path: Path,
        copies: OpenAPI.Map<Path> = [:]
    ) -> [Path] {
        var found: [Path] = []
        visit(value) { reference in
            guard let (file, _) = split(reference), !file.isEmpty else { return }
            guard let target = resolved(file, beside: path, copies: copies) else { return }
            if target != path, !found.contains(target) { found.append(target) }
        }
        return found
    }

    public func joined(_ value: IETF.RFC.`8259`.Value) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        guard !Self.references(of: value, at: path, copies: copies).isEmpty else { return value }
        var taking = Taking(own: value)
        let described = try rewritten(value, in: path, taking: &taking)
        guard !taking.added.isEmpty, var object = described.object else { return described }
        var components = object["components"]?.object ?? IETF.RFC.`8259`.Object()
        for entry in taking.added {
            var section = components[entry.section]?.object ?? IETF.RFC.`8259`.Object()
            section[entry.name] = entry.value
            components[entry.section] = .object(section)
        }
        object["components"] = .object(components)
        return .object(object)
    }

    fileprivate struct Entry {
        var section: String
        var name: String
        var value: IETF.RFC.`8259`.Value
    }

    fileprivate struct Taking {
        var own: IETF.RFC.`8259`.Value
        var names: [String: String] = [:]
        var added: [Entry] = []
    }

    private func rewritten(
        _ value: IETF.RFC.`8259`.Value,
        in file: Path,
        taking: inout Taking
    ) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        if let array = value.array {
            var elements = IETF.RFC.`8259`.Array()
            for element in array { elements.append(try rewritten(element, in: file, taking: &taking)) }
            return .array(elements)
        }
        guard let members = value.object else { return value }
        var object = IETF.RFC.`8259`.Object()
        for member in members {
            if member.key == "$ref", let reference = member.value.string {
                object[member.key] = .string(try renamed(reference, in: file, taking: &taking))
            } else {
                object[member.key] = try rewritten(member.value, in: file, taking: &taking)
            }
        }
        return .object(object)
    }

    private func renamed(_ reference: String, in file: Path, taking: inout Taking) throws(OpenAPI.Error) -> String {
        guard let (named, fragment) = Self.split(reference) else { return reference }
        guard let target = named.isEmpty ? file : Self.resolved(named, beside: file, copies: copies) else { return reference }
        guard target != path else { return "#\(fragment)" }
        guard files[target] != nil else { return reference }
        let parts = fragment.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        guard let place = Self.place(parts) else { throw .unexpected(.string(reference), at: JSON_Schema.Location()) }
        let name = place.name
        let key = "\(target)#\(fragment)"
        let whole = files[target]?.object
        guard let component = parts.count == 2 ? whole?[name] : whole?["components"]?.object?[place.section]?.object?[name] else {
            throw .unexpected(.string(reference), at: JSON_Schema.Location())
        }
        let section = parts.count == 2 && Self.isParameter(component) ? "parameters" : place.section
        if let known = taking.names[key] { return "#/components/\(section)/\(known)" }
        let stated = section == "schemas" ? renames[target.string]?[name] ?? name : name
        var chosen = stated
        for suffix in Self.suffixes(target) {
            guard let held = taking.held(section, chosen),
                !(try same(held, component, at: key, named: chosen, in: target, taking: taking))
            else { break }
            chosen = "\(stated)_\(suffix)"
        }
        taking.names[key] = chosen
        let read = try rewritten(component, in: target, taking: &taking)
        if let held = taking.held(section, chosen) {
            guard chosen == stated || held == read else { throw .unexpected(.string(reference), at: JSON_Schema.Location()) }
        } else {
            taking.added.append(Entry(section: section, name: chosen, value: read))
        }
        return "#/components/\(section)/\(chosen)"
    }

    private static func place(_ parts: [String]) -> (section: String, name: String)? {
        guard parts.first?.isEmpty == true else { return nil }
        if parts.count == 2, !parts[1].isEmpty { return ("schemas", parts[1]) }
        guard parts.count == 4, parts[1] == "components" else { return nil }
        return (parts[2], parts[3])
    }

    private static func isParameter(_ component: IETF.RFC.`8259`.Value) -> Bool {
        guard let object = component.object, object["name"]?.string != nil, let place = object["in"]?.string else { return false }
        return ["path", "query", "header", "cookie"].contains(place)
    }

    private func same(
        _ held: IETF.RFC.`8259`.Value,
        _ component: IETF.RFC.`8259`.Value,
        at key: String,
        named name: String,
        in file: Path,
        taking: Taking
    ) throws(OpenAPI.Error) -> Bool {
        var trial = taking
        trial.names[key] = name
        return held == (try rewritten(component, in: file, taking: &trial))
    }

    private static func visit(_ value: IETF.RFC.`8259`.Value, _ reference: (String) -> Void) {
        if let array = value.array {
            for element in array { visit(element, reference) }
        } else if let members = value.object {
            for member in members {
                if member.key == "$ref", let text = member.value.string {
                    reference(text)
                } else {
                    visit(member.value, reference)
                }
            }
        }
    }

    private static func split(_ reference: String) -> (file: String, fragment: String)? {
        guard let halves = OpenAPI.Generator.Halves(reference, at: "#") else { return nil }
        return (String(halves.before), String(halves.after))
    }

    private static func resolved(_ reference: String, beside path: Path, copies: OpenAPI.Map<Path>) -> Path? {
        if let copy = copies[reference] { return copy }
        guard !reference.contains(":") else { return nil }
        var parts = path.string.split(separator: "/", omittingEmptySubsequences: false).dropLast().map(String.init)
        for part in reference.split(separator: "/").map(String.init) {
            switch part {
            case ".": continue

            case "..":
                if let last = parts.last, last != ".." { parts.removeLast() } else { parts.append(part) }

            default: parts.append(part)
            }
        }
        do throws(Path.Error) {
            return try Path(validating: parts.joined(separator: "/"))
        } catch {
            return nil
        }
    }

    private static func suffixes(_ path: Path) -> [String] {
        var parts = path.string.split(separator: "/").map(String.init).filter { $0 != ".." && $0 != "." }
        guard let last = parts.popLast() else { return [] }
        var suffix = String(last.drop { $0 == "." }.prefix { $0 != "." })
        var found = [suffix]
        for folder in parts.reversed() {
            suffix = "\(folder)_\(suffix)"
            found.append(suffix)
        }
        return found
    }
}

extension OpenAPI.Generator.Bundle.Taking {

    func held(_ section: String, _ name: String) -> IETF.RFC.`8259`.Value? {
        if let held = own.object?["components"]?.object?[section]?.object?[name] { return held }
        return added.first { $0.section == section && $0.name == name }?.value
    }
}
