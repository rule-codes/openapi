# openapi

Use this package when you read or write the OpenAPI description of an HTTP API: its paths, operations, parameters, bodies, responses and schemas, as values. It reads OpenAPI 3.0 and 3.1, and Swagger 2.0, which it turns into the same values as a 3.0 description. The command takes a description in JSON or YAML.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/openapi", branch: "main")`
- `.product(name: "OpenAPI", package: "openapi")`
- `.product(name: "OpenAPI Interface", package: "openapi")`
- `.product(name: "OpenAPI Interface Command", package: "openapi")`, which needs `traits: ["Command"]` on the `.package` line

## Products

- `OpenAPI` (library)
- `OpenAPI Interface` (library), which writes the Swift source of an `@Interface` client of the API a description gives: its contracts with their routes, its types, and a chain of calls over them
- `OpenAPI Interface Command` (library), the command `OpenAPI.Generator.Command.main()` with which a vendor's package writes its interface from the description it keeps (`generate`), and lists what it lacks (`coverage`)

`generate` writes two modules, each into the `Generated` folder of its target under `Sources`: `<Namespace> Types` with the named types, and `<Namespace>` with the contracts, their routes and the chain, which exports the first. The vendor's package declares both targets, declares `enum <Namespace>` in the first and its failure type in the second, and offers one product of the second. A profile with `"oneModule": true` writes both into the `<Namespace>` target instead: across two modules, the compiler reads the call types of the contracts as not copyable. Each module is spread over at most 600 files of about equal size. A profile's `"module"` names the second module and its folder where that is not the namespace, as for a namespace another package declares. A schema no operation refers to is written only when `"records"` names it.

Operations that share a method and an address are told apart in the description's path: `/#X-Amz-Target=Shop.GetItem` sends that header with the call, and takes its name from its `operationId`; `/layers?find=Version` sends that query. A GET whose operation has `x-lists: true` is named `list`, also where its reply does not show that it is a list.

## Traits

- `Command`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Editions

Reads descriptions of OpenAPI 3.0 and 3.1. The names are those of 3.1. A schema of 3.0 keeps its `nullable`; one that writes `exclusiveMaximum` or `exclusiveMinimum` as a Boolean is refused.

## Interface

### OpenAPI

- `OpenAPI` (enum)
- `OpenAPI.Body` (struct)
- `OpenAPI.Callback` (struct)
- `OpenAPI.Component` (enum)
- `OpenAPI.Components` (struct)
- `OpenAPI.Contact` (struct)
- `OpenAPI.Discriminator` (struct)
- `OpenAPI.Document` (struct)
- `OpenAPI.Documentation` (struct)
- `OpenAPI.Error` (enum)
- `OpenAPI.Example` (struct)
- `OpenAPI.Header` (struct)
- `OpenAPI.Info` (struct)
- `OpenAPI.Item` (struct)
- `OpenAPI.License` (struct)
- `OpenAPI.Link` (struct)
- `OpenAPI.Map` (struct)
- `OpenAPI.Media` (struct)
- `OpenAPI.Media.Encoding` (struct)
- `OpenAPI.Method` (enum)
- `OpenAPI.Operation` (struct)
- `OpenAPI.Parameter` (struct)
- `OpenAPI.Parameter.Place` (enum)
- `OpenAPI.Path` (struct)
- `OpenAPI.Path.Part` (enum)
- `OpenAPI.Path.Segment` (struct)
- `OpenAPI.Paths` (struct)
- `OpenAPI.Reference` (struct)
- `OpenAPI.Response` (struct)
- `OpenAPI.Responses` (struct)
- `OpenAPI.Security` (enum)
- `OpenAPI.Security.Flow` (struct)
- `OpenAPI.Security.Flows` (struct)
- `OpenAPI.Security.Kind` (enum)
- `OpenAPI.Security.Place` (enum)
- `OpenAPI.Security.Requirement` (typealias)
- `OpenAPI.Security.Scheme` (struct)
- `OpenAPI.Server` (struct)
- `OpenAPI.Server.Variable` (struct)
- `OpenAPI.Style` (enum)
- `OpenAPI.Tag` (struct)

### OpenAPI_Interface

- `OpenAPI.Generator` (struct)
- `OpenAPI.Generator.Coverage` (struct)
- `OpenAPI.Generator.Error` (enum)
- `OpenAPI.Generator.Gap` (struct)
- `OpenAPI.Generator.Gap.Kind` (enum)
- `OpenAPI.Generator.Output` (struct)
- `OpenAPI.Generator.Output.Module` (struct)
- `OpenAPI.Generator.Profile` (struct)
- `OpenAPI.Generator.Profile.Spelling` (struct)
- `OpenAPI.Generator.Record` (struct)
- `OpenAPI.Generator.Record.Change` (struct)
- `OpenAPI.Generator.Refusal` (struct)
- `OpenAPI.Generator.Refusal.Kind` (enum)
- `OpenAPI.Generator.Refusal.Reason` (enum)

### OpenAPI_Interface_Command

- `OpenAPI.Generator.Command` (enum)
- `OpenAPI.Generator.Command.Coverage` (struct)
- `OpenAPI.Generator.Command.Error` (enum)
- `OpenAPI.Generator.Command.Generate` (struct)
- `OpenAPI.Generator.Command.Places` (struct)
