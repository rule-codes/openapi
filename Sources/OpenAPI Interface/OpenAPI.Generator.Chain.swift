extension OpenAPI.Generator {

    struct Chain {

        let profile: Profile

        private(set) var files: OpenAPI.Map<String> = [:]

        private(set) var names: OpenAPI.Map<String> = [:]

        private(set) var refusals: [Refusal] = []

        private var entries: Set<String> = []

        init(_ profile: Profile) {
            self.profile = profile
        }
    }
}

extension OpenAPI.Generator.Chain {

    typealias Name = OpenAPI.Generator.Name
    typealias Call = OpenAPI.Generator.Call

    private struct Link {
        let name: String
        let node: Node
        let held: [Call.Parameter]
        let own: [Node.Step]
        let trail: [String]
    }

    mutating func write(_ calls: [Call]) {
        var root = Node()
        for call in calls { root.insert(call, call.steps[...], profile) }
        let namespace = profile.namespace
        let full = "\(namespace).Path"
        let (members, links) = members(root, full, [], root.steps, [], indent: 2)
        files["Path"] = """
            extension \(namespace) {
                public struct Path: Sendable {
            \(members)
                    public init(_ api: \(namespace).API) { contract = api }
                }
            }

            """
        for link in links { files["Path.\(link.name)"] = "extension \(full) {\n\(text(link, full, indent: 1))}\n" }
        for entry in profile.steps.names where !entries.contains(entry) {
            refusals.append(.init(kind: .step, entry: entry, reason: .unknown))
        }
    }

    private mutating func text(_ link: Link, _ outer: String, indent: Int) -> String {
        let space = String(repeating: "    ", count: indent)
        let full = "\(outer).\(link.name)"
        let (members, links) = members(link.node, full, link.held, link.own, link.trail, indent: indent + 1)
        let nested = links.reduce(into: "") { $0 += "\n" + text($1, full, indent: indent + 1) }
        return "\(space)public struct \(link.name): Sendable {\n\(members)\(nested)\(space)}\n"
    }

    private mutating func members(
        _ node: Node,
        _ full: String,
        _ held: [Call.Parameter],
        _ own: [Node.Step],
        _ trail: [String],
        indent: Int
    ) -> (text: String, links: [Link]) {
        let space = String(repeating: "    ", count: indent)
        var lines = ["let contract: \(profile.namespace).API"] + held.map { "let \($0.label): \($0.type)" }
        var links: [Link] = []
        var used = Set(node.words.map { Name($0).type })

        let offers = node.words.flatMap { node.children[$0]?.steps ?? [] }.compactMap(\.name)
        let shared = Set(offers.filter { offer in offers.count { $0 == offer } > 1 })
        var named: [Node.Step] = []
        for word in node.words {
            guard let child = node.children[word] else { continue }
            let name = Name(word)
            lines.append("public var \(Name.escaped(name.property)): \(full).\(name.type) { \(Self.value(held)) }")
            let isOwn = { (step: Node.Step) in step.given == nil && step.name.map(shared.contains) ?? true }
            let own = child.steps.filter(isOwn)
            links.append(Link(name: name.type, node: child, held: held, own: own, trail: trail + [name.property]))
            named += child.steps.filter { !isOwn($0) }
        }
        for (step, name) in named.map({ ($0, $0.name) }) + own.map({ ($0, $0.given) }) {
            let parameters = step.parameters(after: held)
            check(step, shared)
            var type = name.map(Name.capitalized) ?? "Item"
            while used.contains(type) { type += "Step" }
            used.insert(type)
            let list = parameters.map { "_ \($0.label): \($0.type)" }.joined(separator: ", ")
            let function = name.map(Name.escaped) ?? "callAsFunction"
            lines.append("public func \(function)(\(list)) -> \(full).\(type) { \(Self.value(held + parameters)) }")
            let labels = "(" + parameters.map { _ in "_:" }.joined() + ")"
            let place = name.map { trail + [$0 + labels] } ?? trail.dropLast() + [(trail.last ?? "") + labels]
            links.append(Link(name: type, node: step.node, held: held + parameters, own: [], trail: place))
        }
        var names: Set<String> = []
        var written: [String] = []
        for call in node.calls {
            let name = names.contains(call.route.name) ? call.name : call.route.name
            names.insert(name)
            written.append(name)
            self.names[call.route.key] = (trail + [name]).joined(separator: ".")
            lines.append(method(call, name, held))
        }
        let steps = node.steps.compactMap(\.name) + node.words.map { Name($0).property }
        var replies = names.union(steps)
        for (call, name) in zip(node.calls, written) where call.answer.body != nil {
            var reply = name == "callAsFunction" ? "reply" : name + "Reply"
            while !replies.insert(reply).inserted { reply += "Value" }
            lines.append(method(call, reply, held, isWhole: true))
        }
        return (lines.map { "\(space)\($0)\n" }.joined(), links)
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

    private static func value(_ held: [Call.Parameter]) -> String {
        ".init(" + (["contract"] + held.map(\.label)).map { "\(Name.argument($0)): \($0)" }.joined(separator: ", ") + ")"
    }

    private func method(_ call: Call, _ name: String, _ held: [Call.Parameter], isWhole: Bool = false) -> String {
        let rest = call.parameters.dropFirst(held.count)
        var parameters = rest.map { "\(Name.argument($0.label)): \($0.type)" }
        var arguments =
            held.map { "\(Name.argument($0.label)): self.\($0.label)" } + rest.map { "\(Name.argument($0.label)): \($0.label)" }
        if call.inputs.count == 1, let fields = call.inputs[0].fields {
            parameters += fields.map(\.declaration)
            let values = fields.map { "\(Name.argument($0.label)): \($0.label)" }.joined(separator: ", ")
            arguments.append("\(call.inputs[0].type)(\(values))")
        } else {
            parameters += call.inputs.map { "_ \($0.label): \($0.type)" }
            arguments += call.inputs.map(\.label)
        }
        var target = (["self.contract"] + call.route.place.map { Name.escaped(Name($0).property) }).joined(separator: ".")
        if call.name != "callAsFunction" { target += ".\(Name.escaped(call.name))" }
        let list = parameters.joined(separator: ", ")
        let failure = "\(profile.namespace).Failure"
        let body = isWhole ? nil : call.answer.body
        let sent = "try await \(target)(\(arguments.joined(separator: ", ")))"
        let statement =
            switch body {
            case nil: sent
            case ""?: "_ = \(sent)"
            default: "\(sent).body"
            }
        return "public func \(Name.escaped(name))(\(list)) async throws(\(failure))\(body ?? call.answer.result) { \(statement) }"
    }
}
