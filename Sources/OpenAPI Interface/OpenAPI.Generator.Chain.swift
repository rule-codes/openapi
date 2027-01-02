extension OpenAPI.Generator {

    struct Chain {

        let profile: Profile

        private(set) var files: OpenAPI.Map<String> = [:]

        private(set) var names: OpenAPI.Map<String> = [:]

        private(set) var refusals: [Refusal] = []

        private(set) var reached: OpenAPI.Map<[String]> = [:]

        private var places: Set<String> = []

        private var entries: Set<String> = []

        private var shadowed: Set<String> = []

        init(_ profile: Profile) {
            self.profile = profile
        }
    }
}

extension OpenAPI.Generator.Chain {

    typealias Name = OpenAPI.Generator.Name
    typealias Call = OpenAPI.Generator.Call

    private struct Stem: CustomStringConvertible {
        let description: String
    }

    private struct Link {
        let name: String
        let entry: String
        let node: Node
        let held: [Call.Parameter]
        let own: [Node.Step]
        let trail: [String]
    }

    mutating func write(_ calls: [Call]) {
        var root = Node()
        for call in calls { root.insert(call, call.steps[...], profile) }
        checkWords(of: calls)
        shadowed = Self.shadowed(below: root, holding: [])
        if !calls.isEmpty { writePaths(below: root) }
        for entry in profile.steps.names where !entries.contains(entry) {
            refusals.append(.init(kind: .step, entry: entry, reason: .unknown))
        }
    }

    private mutating func writePaths(below root: Node) {
        let namespace = profile.namespace
        let full = "\(namespace).Path"
        let (members, links) = members(root, full, [], root.steps, [])
        files["Path"] = """
            extension \(namespace) {
                public struct Path: Sendable {
                    package let contract: \(namespace).API

                    public init(_ api: \(namespace).API) { contract = api }
                }
            }

            """ + Self.extended(full, members)
        let stem = Stem(description: "Path")
        reach(stem)
        for link in links { write(link, full, stem) }
    }

    private mutating func reach(_ stem: Stem) {
        reached[stem.description] = places.sorted()
        places = []
    }

    private mutating func checkWords(of calls: [Call]) {
        var beside: [String: Set<String>] = [:]
        var named: [(entry: String, parent: String, given: String)] = []
        for call in calls {
            var rest = call.steps[...]
            while let step = rest.popFirst() {
                guard let word = step.literal else { continue }
                let place = call.steps.dropLast(rest.count)
                let entry = OpenAPI.Generator.Route.entry(place, profile)
                let parent = OpenAPI.Generator.Route.entry(place.dropLast(), profile)
                guard let given = profile.steps[entry] else {
                    beside[parent, default: []].insert(Name(word).property)
                    continue
                }
                if entries.insert(entry).inserted { named.append((entry, parent, given)) }
            }
        }
        for (entry, parent, given) in named {
            if !Name.isProperty(given) {
                refusals.append(.init(kind: .step, entry: entry, reason: .invalid))
            } else if Name.Clash.areas(besideRun: false).contains(given) || beside[parent, default: []].contains(given) {
                refusals.append(.init(kind: .step, entry: entry, reason: .taken))
            } else {
                beside[parent, default: []].insert(given)
            }
        }
    }

    private mutating func write(_ link: Link, _ outer: String, _ parent: Stem) {
        let full = "\(outer).\(link.name)"
        let stem = Stem(description: "\(parent).\(link.name)")
        let (members, links) = members(link.node, full, link.held, link.own, link.trail)
        let stored = ["contract: \(profile.namespace).API"] + link.held.map { "\(self.stored($0.label)): \($0.type)" }
        files[stem.description] = """
            extension \(outer) {
                public struct \(link.name): Sendable {
            \(stored.map { "        package let \($0)\n" }.joined())    }
            }

            """ + Self.extended(outer, [link.entry]) + Self.extended(full, members)
        reach(stem)
        for link in links { write(link, full, stem) }
    }

    private static func extended(_ name: String, _ members: [String]) -> String {
        members.isEmpty ? "" : "\nextension \(name) {\n" + members.map { "    \($0)\n" }.joined(separator: "\n") + "}\n"
    }

    private mutating func members(
        _ node: Node,
        _ full: String,
        _ held: [Call.Parameter],
        _ own: [Node.Step],
        _ trail: [String]
    ) -> (members: [String], links: [Link]) {
        var lines: [String] = []
        var links: [Link] = []
        let namespace = profile.namespace
        var used = Set(node.words.map { Self.type($0, of: namespace) }).union(Name.Clash.everywhere).union(Name.Clash.first(of: namespace))

        let children = node.words.compactMap { word in node.children[word].map { (word: word, node: $0) } }
        let offers = children.flatMap(\.node.steps).compactMap(\.name)
        let shared = Set(offers.filter { offer in offers.count { $0 == offer } > 1 })
        var named: [Node.Step] = []
        for (word, child) in children {
            let name = Name(word)
            let entry = "public var \(Name.escaped(name.property)): \(full).\(Self.type(word, of: namespace)) { \(value(held)) }"
            let isOwn = { (step: Node.Step) in step.given == nil && step.name.map(shared.contains) ?? true }
            let own = child.steps.filter(isOwn)
            links.append(Link(name: Self.type(word, of: namespace), entry: entry, node: child, held: held, own: own, trail: trail + [name.property]))
            named += child.steps.filter { !isOwn($0) }
        }
        for (step, name) in named.map({ ($0, $0.name) }) + own.map({ ($0, $0.given) }) {
            let parameters = step.parameters(after: held)
            check(step, shared)
            let type = Name.Free(reserved: used, word: "Step")(name.map(Name.capitalized) ?? "Item")
            used.insert(type)
            let list = parameters.map { "_ \(Name.local($0.label)): \($0.type)" }.joined(separator: ", ")
            let function = name.map(Name.escaped) ?? "callAsFunction"
            let entry = "public func \(function)(\(list)) -> \(full).\(type) { \(value(held, adding: parameters)) }"
            let labels = "(" + parameters.map { _ in "_:" }.joined() + ")"
            let place = name.map { trail + [$0 + labels] } ?? trail.dropLast() + [(trail.last ?? "") + labels]
            links.append(Link(name: type, entry: entry, node: step.node, held: held + parameters, own: [], trail: place))
        }
        var names: Set<String> = []
        var written: [String] = []
        for call in node.calls {
            let name = names.contains(call.step) ? call.name : call.step
            names.insert(name)
            written.append(name)
            var place = "API"
            for word in call.route.place {
                place += ".\(Name(word).type)"
                places.insert(place)
            }
            self.names[call.key] = (trail + [name]).joined(separator: ".")
            lines.append(method(call, name, held))
        }
        let steps = node.steps.compactMap(\.name) + node.words.map { Name($0).property }
        let replies = names.union(steps)
        for (call, name) in zip(node.calls, written) where call.answer.body != nil {
            let reply = Name.Free(reserved: replies)(name == "callAsFunction" ? "reply" : name + "Reply")
            lines.append(method(call, reply, held, isWhole: true))
        }
        return (lines, links)
    }

    private mutating func check(_ step: Node.Step, _ shared: Set<String>) {
        entries.insert(step.entry)
        guard let given = step.given else { return }
        if !Name.isProperty(given) {
            refusals.append(.init(kind: .step, entry: step.entry, reason: .invalid))
        } else if shared.contains(given) {
            refusals.append(.init(kind: .step, entry: step.entry, reason: .taken))
        }
    }

    private static func type(_ word: String, of namespace: String) -> String {
        let type = Name(word).type
        let hides = namespace.split(separator: ".").first.map(String.init) == type
        return hides || Name.Clash.everywhere.contains(type) ? type + "Step" : type
    }

    private static func shadowed(below node: Node, holding held: [Call.Parameter]) -> Set<String> {
        var taken = Set(node.words.map { Name($0).property })
        taken.formUnion(node.calls.filter { $0.parameters.count == held.count && $0.inputs.isEmpty }.map(\.step))
        var shadowed = taken.intersection(held.map(\.label))
        for child in node.words.compactMap({ node.children[$0] }) {
            shadowed.formUnion(Self.shadowed(below: child, holding: held))
        }
        for step in node.steps {
            shadowed.formUnion(Self.shadowed(below: step.node, holding: held + step.parameters(after: held)))
        }
        return shadowed
    }

    private func stored(_ label: String) -> String {
        shadowed.contains(label) ? label + "Held" : label
    }

    private func value(_ held: [Call.Parameter], adding parameters: [Call.Parameter] = []) -> String {
        let values =
            held.map { (stored($0.label), Name.member(stored($0.label))) } + parameters.map { (stored($0.label), Name.local($0.label)) }
        return ".init(" + ([("contract", "contract")] + values).map { "\(Name.argument($0.0)): \($0.1)" }.joined(separator: ", ") + ")"
    }

    private static func fields(of inputs: [Call.Input], beside labels: [String]) -> [[OpenAPI.Generator.Types.Parameter]]? {
        let fields = inputs.compactMap(\.fields)
        guard !inputs.isEmpty, fields.count == inputs.count else { return nil }
        let names = labels + fields.flatMap { $0.map(\.label) }
        return Set(names).count == names.count ? fields : nil
    }

    private func method(_ call: Call, _ name: String, _ held: [Call.Parameter], isWhole: Bool = false) -> String {
        let rest = call.parameters.dropFirst(held.count)
        var parameters = rest.map { "\(Name.parameter($0.label)): \($0.type)" }
        var arguments =
            held.map { "\(Name.argument($0.label)): self.\(stored($0.label))" } + rest.map { "\(Name.argument($0.label)): \(Name.local($0.label))" }
        if let given = Self.fields(of: call.inputs, beside: rest.map(\.label)) {
            let fields = zip(call.inputs, given).filter { $0.0.label != "headers" } + zip(call.inputs, given).filter { $0.0.label == "headers" }
            let asked = fields.flatMap(\.1)
            parameters += (asked.filter(\.initial.isEmpty) + asked.filter { !$0.initial.isEmpty }).map(\.declaration)
            arguments += zip(call.inputs, given).map { input, fields in "\(input.type)(\(fields.map(\.argument).joined(separator: ", ")))" }
        } else {
            parameters += call.inputs.map { "_ \($0.label): \($0.type)\($0.type.hasSuffix("?") ? " = nil" : "")" }
            arguments += call.inputs.map(\.label)
        }
        let list = parameters.joined(separator: ", ")
        let failure = "\(profile.namespace).Failure"
        let body = isWhole ? nil : call.answer.body
        let sent = "try await \(call.target)(\(arguments.joined(separator: ", ")))"
        let statement =
            switch body {
            case nil: sent
            case ""?: "_ = \(sent)"
            default: "\(sent).body"
            }
        let reason = call.route.deprecation ?? (call.route.isDeprecated ? "The description marks this call as deprecated." : nil)
        let mark = reason.map { "@available(*, deprecated, message: \(Name.literal($0)))\n    " } ?? ""
        return "\(mark)public func \(Name.escaped(name))(\(list)) async throws(\(failure))\(body ?? call.answer.result) { \(statement) }"
    }
}
