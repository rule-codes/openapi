extension OpenAPI.Generator {

    struct Mention<Text: StringProtocol> {

        let before: Character?

        let after: Text.SubSequence
    }
}

extension OpenAPI.Generator.Mention {

    static func all(of name: String, in text: Text) -> [Self] {
        text.ranges(of: name).map { range in
            Self(before: text[..<range.lowerBound].last, after: text[range.upperBound...])
        }
    }
}
