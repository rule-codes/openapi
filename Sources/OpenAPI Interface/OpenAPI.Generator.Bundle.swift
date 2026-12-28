public import IETF_RFC_8259
import JSON_Schema
public import OpenAPI
public import Path

extension OpenAPI.Generator {

    public struct Bundle: Sendable, Hashable {

        public var path: Path

        public var files: [Path: IETF.RFC.`8259`.Value]

        public init(path: Path, files: [Path: IETF.RFC.`8259`.Value] = [:]) {
            self.path = path
            self.files = files
        }
    }
}

extension OpenAPI.Generator.Bundle {

    public static func references(of value: IETF.RFC.`8259`.Value, at path: Path) -> [Path] {
        var found: [Path] = []
        visit(value) { reference in
            guard let (file, _) = split(reference), !file.isEmpty else { return }
            guard let target = resolved(file, beside: path) else { return }
            if target != path, !found.contains(target) { found.append(target) }
        }
        return found
    }

    public func joined(_ value: IETF.RFC.`8259`.Value) throws(OpenAPI.Error) -> IETF.RFC.`8259`.Value {
        guard !Self.references(of: value, at: path).isEmpty else { return value }
        var taking = Taking(own: value)
        let described = try rewritten(value, in: path, taking: &taking)
        guard !taking.added.isEmpty else { return described }
        var object = described.object ?? IETF.RFC.`8259`.Object()
        var components = object["components"]?.object ?? IETF.RFC.`8259`.Object()
        for entry in taking.added {
            var section = components[entry.section]?.object ?? IETF.RFC.`8259`.Object()
            section[entry.name] = entry.value
            components[entry.section] = .object(section)
        }
        object["components"] = .object(components)
        return .object(object)
    }

    private struct Entry {
        var section: String
        var name: String
        var value: IETF.RFC.`8259`.Value
    }

    private struct Taking {
        var own: IETF.RFC.`8259`.Value
        var names: [String: String] = [:]
        var added: [Entry] = []

        func held(_ section: String, _ name: String) -> IETF.RFC.`8259`.Value? {
            if let held = own.object?["components"]?.object?[section]?.object?[name] { return held }
            return added.first { $0.section == section && $0.name == name }?.value
        }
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
        guard let target = named.isEmpty ? file : Self.resolved(named, beside: file) else { return reference }
        guard target != path else { return "#\(fragment)" }
        guard files[target] != nil else { return reference }
        let parts = fragment.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 4, parts[0].isEmpty, parts[1] == "components" else {
            throw .unexpected(.string(reference), at: JSON_Schema.Location())
        }
        let section = parts[2]
        let name = parts[3]
        let key = "\(target)#\(fragment)"
        if let known = taking.names[key] { return "#/components/\(section)/\(known)" }
        guard let component = files[target]?.object?["components"]?.object?[section]?.object?[name] else {
            throw .unexpected(.string(reference), at: JSON_Schema.Location())
        }
        var chosen = name
        if let held = taking.held(section, name), !(try same(held, component, at: key, in: target, taking: taking)) {
            chosen = "\(name)_\(Self.stem(target))"
        }
        taking.names[key] = chosen
        let read = try rewritten(component, in: target, taking: &taking)
        if let held = taking.held(section, chosen) {
            guard chosen == name || held == read else { throw .unexpected(.string(reference), at: JSON_Schema.Location()) }
        } else {
            taking.added.append(Entry(section: section, name: chosen, value: read))
        }
        return "#/components/\(section)/\(chosen)"
    }

    private func same(
        _ held: IETF.RFC.`8259`.Value,
        _ component: IETF.RFC.`8259`.Value,
        at key: String,
        in file: Path,
        taking: Taking
    ) throws(OpenAPI.Error) -> Bool {
        var trial = taking
        trial.names[key] = String(key.split(separator: "/").last ?? "")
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
        guard let hash = reference.firstIndex(of: "#") else { return nil }
        let file = String(reference[..<hash])
        guard !file.contains(":") else { return nil }
        return (file, String(reference[reference.index(after: hash)...]))
    }

    private static func resolved(_ reference: String, beside path: Path) -> Path? {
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

    private static func stem(_ path: Path) -> String {
        let file = path.string.split(separator: "/").last.map(String.init) ?? path.string
        return file.split(separator: ".").first.map(String.init) ?? file
    }
}
