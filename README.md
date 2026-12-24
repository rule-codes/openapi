# openapi

Use this package when you read or write the OpenAPI description of an HTTP API: its paths, operations, parameters, bodies, responses and schemas, as values.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/openapi", branch: "main")`
- `.product(name: "OpenAPI", package: "openapi")`
- `.product(name: "OpenAPI Interface", package: "openapi")`

## Products

- `OpenAPI` (library)
- `OpenAPI Interface` (library), which writes the Swift source of an `@Interface` client of the API a description gives: its contracts with their routes, its types, and a chain of calls over them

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
- `OpenAPI.Generator.Gap` (struct)
- `OpenAPI.Generator.Gap.Kind` (enum)
- `OpenAPI.Generator.Output` (struct)
- `OpenAPI.Generator.Profile` (struct)
