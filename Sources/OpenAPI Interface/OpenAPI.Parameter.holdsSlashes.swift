import OpenAPI

extension OpenAPI.Parameter {
    var holdsSlashes: Bool { reserved == true || extensions["x-multi-segment"]?.bool == true }
}
