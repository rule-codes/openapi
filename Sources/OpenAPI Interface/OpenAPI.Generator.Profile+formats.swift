extension OpenAPI.Generator.Profile {

    var known: [OpenAPI.Generator.Format] {
        let named = formatTypes.map { name, stated in
            OpenAPI.Generator.Format(
                name: name,
                value: stated.type,
                modules: OpenAPI.Generator.Format.Modules(type: stated.module, json: stated.json, form: stated.form),
                isOwn: stated.isItself
            )
        }
        return named + OpenAPI.Generator.Format.standard.filter { formatTypes[$0.name] == nil } + [.number]
    }
}
