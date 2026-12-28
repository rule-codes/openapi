extension OpenAPI.Generator.Route {

    struct Demands: Hashable {
        let fixed: Int
        let asked: Int
    }
}

extension OpenAPI.Generator.Route.Demands: Comparable {
    static func < (one: Self, other: Self) -> Bool { (one.fixed, one.asked) < (other.fixed, other.asked) }
}
