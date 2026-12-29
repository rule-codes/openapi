extension OpenAPI.Generator {

    struct Halves {

        let before: Substring

        let after: Substring
    }
}

extension OpenAPI.Generator.Halves {

    init?(_ text: some StringProtocol, at mark: String) {
        let parts = Substring(text).split(separator: mark, maxSplits: 1, omittingEmptySubsequences: false)
        guard parts.count == 2, let before = parts.first, let after = parts.last else { return nil }
        self.init(before: before, after: after)
    }

    init?(_ text: some StringProtocol, atLast mark: Character) {
        let text = Substring(text)
        guard text.contains(mark) else { return nil }
        var before = text
        while let last = before.popLast(), last != mark {}
        self.init(before: before, after: text.dropFirst(before.count).dropFirst())
    }
}
