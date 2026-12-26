extension OpenAPI.Generator.Name {

    struct Free {

        let reserved: Set<String>

        let taken: Set<String>

        let word: String

        init(reserved: Set<String> = [], taken: Set<String> = [], word: String = "Value") {
            self.reserved = reserved
            self.taken = taken
            self.word = word
        }
    }
}

extension OpenAPI.Generator.Name.Free {

    func callAsFunction(_ name: String) -> String {
        let name = reserved.contains(name) && !name.hasSuffix(word) ? name + word : name
        guard isTaken(name) else { return name }
        let base = name.last?.isNumber == true ? name + "_" : name
        var number = 2
        while isTaken("\(base)\(number)") { number += 1 }
        return "\(base)\(number)"
    }

    private func isTaken(_ name: String) -> Bool { reserved.contains(name) || taken.contains(name) }
}
