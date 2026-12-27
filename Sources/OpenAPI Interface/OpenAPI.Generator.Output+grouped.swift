extension OpenAPI.Generator.Output {

    static func total(_ sizes: some Swift::Sequence<Int>) -> Int { sizes.reduce(0) { $0 + $1 } }

    static func grouped<Element>(_ elements: [Element], within limit: Int, by size: (Element) -> Int) -> [[Element]] {
        let sized = elements.map { (element: $0, size: size($0)) }
        let total = total(sized.map(\.size))
        let share = limit < 1 ? 0 : total <= limit ? total : total / ((total - 1) / limit + 1)
        var groups: [[Element]] = []
        var group: [Element] = []
        var held = 0
        for (element, size) in sized {
            if held > 0, held + size / 2 > share {
                groups.append(group)
                group = []
                held = 0
            }
            group.append(element)
            held += size
        }
        return group.isEmpty ? groups : groups + [group]
    }
}
