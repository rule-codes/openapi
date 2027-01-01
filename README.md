# openapi

Use this package when you read or write the OpenAPI description of an HTTP API: its paths, operations, parameters, bodies, responses and schemas, as values. It reads OpenAPI 3.0 and 3.1, and Swagger 2.0, which it turns into the same values as a 3.0 description. The command takes a description in JSON or YAML, a GraphQL schema, and the WSDL 1.1 description of a SOAP service.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/openapi", branch: "main")`
- `.product(name: "OpenAPI", package: "openapi")`
- `.product(name: "OpenAPI Interface", package: "openapi")`
- `.product(name: "OpenAPI Interface Command", package: "openapi")`, which needs `traits: ["Command"]` on the `.package` line, and `traits: ["Command", "WSDL"]` for a WSDL description
- `.product(name: "OpenAPI WSDL", package: "openapi")`, which needs `traits: ["WSDL"]`

## Products

- `OpenAPI` (library)
- `OpenAPI Interface` (library), which writes the Swift source of an `@Interface` client of the API a description gives: its contracts with their routes, its types, and a chain of calls over them
- `OpenAPI WSDL` (library), which gives a WSDL 1.1 description of a SOAP service as an OpenAPI description, from which the client is written as from any other
- `OpenAPI Interface Command` (library), the command `OpenAPI.Generator.Command.main()` with which a vendor's package writes its interface from the description it keeps (`generate`), and lists what it lacks (`coverage`)

`generate` writes at least two modules, each into the `Generated` folder of its target under `Sources`:

- `<Namespace> Types`, the named types. Where they are large, the types that others are made of stand in `<Namespace> Types 1`, `2` and so on below it, and it exports those. A property that closes a loop of types, or whose object stores more than 256 words, is held in a box, `<Namespace>.Indirect` (`Looped` in a form, `Nested` in XML), and read with `.value`.
- `<Namespace> Contracts 1`, `2` and so on, only where the API is large: the contracts and routes of whole areas, in modules of about equal size. An area too large for one module gives its own areas modules in the same way, and a contract that is large by itself its request types.
- `<Namespace> Calls 1`, `2` and so on, only where the chain of calls is long: the first with the root contract and the beginning of the chain, each next one with the steps that follow.
- `<Namespace>`, the root contract `<Namespace>.API`, the areas that have no module of their own, and the chain of calls, or its last part. It exports the others, so a user imports this one alone.

The types of a namespace within another, such as `Google.PubSub`, stand in `Google PubSub Types`; a profile's `"typesModule"` gives that module, and those below it, another name, as where a word of the namespace is written apart: `"typesModule": "Google Pub Sub Types"`. The vendor's package declares a target for each folder and offers one product of `<Namespace>`. It declares `enum <Namespace>` in the lowest module of types (`<Namespace> Types 1`, or `<Namespace> Types` where there is one) and its failure type in `<Namespace> Types`. Where another package declares the outer namespace (`Google` in `Google.PubSub`), the profile names its module as `"outer"`, and the lowest module of types exports it. It does the same where another package declares a namespace that has no outer part (`{"namespace": "Bluesky", "outer": "Bluesky"}`): the package then declares no enum of its own, each file that writes the namespace imports that module, and a module of types imports a lower one only for a type it names there.

A fixed word wins over a parameter at the same place, whatever the order of the description: the route with the parameter states `HTTP.Segments.Except` with the paths of the routes of the same method that win over it.

Each module of contracts declares a type of its own that holds them. `Shop.API.Orders` is another name of `ShopContracts1.Orders`, and an extension of either is one of both. A user of one area alone imports `Shop Contracts 1` and writes the second name; which number an area has can change when the package is generated again.

Each module is spread over at most 600 files of about equal size, or as many as the profile's `"files"` says: in a debug build each file is a job of its own. A package of 8,500 files took the build system itself over 10 GB, and in 2,900 files 9 GB. A profile's `"module"` names the last module and its folder, and opens the names of the contracts' modules, where that is not the namespace, as for a namespace another package declares. A schema no operation refers to is written only when `"records"` names it. Four compilers at once, each on a full module of types, take more than 16 GB in a release build. Where a package has that many, `"typesShare": 60` in the profile gives a module of types at most 60 percent of what it holds otherwise, so there are more of them. `"contractsShare"` does the same for the modules of contracts. In a debug build each more of them costs the build system memory, so lower it only where the compiler fails on a module of contracts.

A multipart body other than `multipart/form-data` whose schema is `binary` is an `HTTP.Body.Media`: the bytes, and the media type with the boundary that the caller chose. So is a body of the format `binary` whose only media type is a range, such as `image/*` or `*/*`: the caller names the type.

A request body offered in several content types has one call where the types say the same thing in two forms, as JSON and form fields do, and a call more for each type under which the content differs: NDJSON and CSV always, a form with a file beside JSON without one, and any other type whose schema differs, a further JSON type included. The further call is named after its type, as `createNDJSON`, `createCSV`, `createJSON`, `createMultipart` or `createSDP`; a second type of JSON gives its own name, as `createOrderV2` for `application/vnd.order.v2+json`. Its key is the operation's with the type behind it, `POST /documents#Content-Type=text/csv`, under which the profile can name it. A parameter that states `"x-content-types": ["text/csv"]` belongs to the calls of those types alone. A body of NDJSON whose schema is one string is sent as it is given, as bytes.

Operations that share a method and an address are told apart in the description's path: `/#X-Amz-Target=Shop.GetItem` sends that header with the call, and takes its name from its `operationId`; `/layers?find=Version` sends that query. A query value that is the operation's `operationId` gives the call its name. A mark, a word behind `#` that holds no `=`, tells two operations apart and is not sent: `/box?comp=block#stage` beside `/box?comp=block#stageFromUrl`. Each takes its name from its `operationId`, `coverage` counts each by its name and its address, and a router tries the one that asks for more headers and query parameters first. Microsoft's `x-ms-paths` of a Swagger 2.0 description is read so: its addresses stand beside those of `paths`, and what only tells them apart there (`_overload=breakLease`, or a word without a value) is the mark. The method `QUERY` (the member `query` of a path, which OpenAPI 3.2 adds) gives the call `query`, and the vendor's package takes `ietf-rfc-10008` for it. A GET whose operation has `x-lists: true` is named `list`, also where its reply does not show that it is a list, and one with `x-lists: false` is named `get`, also where its reply looks like a list. Without `x-lists` the reply decides. A GET that is named `get` though its reply is an object with one list beside a cursor or a count is printed by `generate` as a name to look at, until the record holds it; nothing is renamed by itself.

Where a success reply declares headers, or an operation has more than one success status, a call gives the body as any other does, and the same call with `Reply` after its name gives the whole reply:

```swift
let issues = try await github.repos("rule-codes", "openapi").issues.list()
let reply = try await github.repos("rule-codes", "openapi").issues.listReply()
reply.body             // the issues
reply.headers.link     // the header Link, or nil where the reply has none
reply.status           // the status the vendor answered with
```

A header that the description gives through `content` in JSON, of a request or of a reply, is a value of the type its schema names. It is written as JSON in ASCII alone, with every other character as `\uXXXX`, and read from JSON. In the arguments of a tool or a command line it is the text of that JSON. A header whose `content` is not JSON is left out, and `coverage` lists it as `header without a type` or `reply header without a type`.

A query parameter that the description gives through `content` in JSON, such as `filter={"state":"open"}`, is a `JSON.Text` of the type its schema names, and a list there is one parameter that holds a JSON list. The vendor's package takes `form` with the trait `JSON`:

```swift
let orders = try await shop.orders.list(filter: .init(.init(state: "open")), fields: .init(["id"]))
```

The contract's own function always gives the whole reply, an `HTTP.Reply.Message` of http-router. An operation that states no success but a redirect (302, 303 and so on, not 304) gives that reply, so `authorize.getReply()` holds its `Location`; where the client follows redirects by itself, the reply has the status of what it led to and no `Location`. Content described with the redirect is the body of what it leads to: it is optional, since only a client that follows gets it. A redirect beside a success is not read, unless its response states `"x-success": true`: it then is a status of the reply beside the others, as for the 308 with which a resumable upload answers a part that is not the last. A header the description requires is not optional, and a reply without it is unreadable. Where a status such as 204 has no body, the body is optional; where statuses have different bodies, it is an enumeration with a case per status. The media type of a reply is no header of it where the description states it; where a reply that declares `Content-Type` states a range such as `*/*`, or no content, as for a HEAD, only the reply knows it, and the header is given as any other. A profile leaves headers out by name with `"omitted"`, of requests and of replies, and `coverage` lists each declared header that is neither written nor left out.

An operation the description marks as `deprecated` is a deprecated call in the chain of calls, so the compiler warns who uses it. The contract's own function carries no mark. An operation that states `x-deprecated`, a text, is marked with that text, such as the day the vendor removes the call and what takes its place.

A field or a value that the vendor calls deprecated is named in the profile, with the text the compiler shows, by schema and property, or by schema and enumerated value:

```json
{"deprecations": {"ItemType": {"Kept": "Use Part."}, "ConditionType": {"Used": "Removed on 1 March 2030."}}}
```

It is written into the description as `x-deprecated`, beside the property or on the enumeration. A name that is not there is refused. The mark is written on the types of XML and on those of a form whose names are not plain (`IndexedForm`, `DottedForm`); on a type in JSON it is not written yet.

Within a contract, the operations whose path has a word after a parameter, such as `/topics/{id}:publish`, come first: a router tries them in this order, and `/topics/{id}` would take the word as part of the id.

A schema that states a `discriminator` with a `mapping`, and whose every mapped schema takes it in with `allOf`, is their union: each of them holds the base's properties as its own. TypeSpec writes its unions this way. Where the property that tells the members of a choice apart is a whole number, the words of the `mapping` are read as numbers.

### How a vendor's package is made from its description

Before the first `generate`, which writes the record that fixes the names:

- **Read the vendor's server or client code where it is open**, and correct the description by it. `coverage` compares the sources with the description, so it finds no wrong address or method, no reply the vendor sends as bytes while the description states JSON, no upload the description leaves out and no wrong word on authentication. A description made from a server's routes can list paths with no body or reply at all, and `coverage` calls that complete.
- **Correct what the generator does not read well.** A choice of objects that state no required field is read as its first member: state a field the vendor always sends as `required`. `patternProperties` is not read: state `additionalProperties`. A wildcard in a path is a parameter with `allowReserved`, which keeps its slashes. A second operation at the same method and address is a path of its own, told apart as `/path#Content-Type=application/octet-stream`.
- **Corrections are a merge patch.** A renamed path needs `null` under its old name, and a changed reply needs `null` for each status it replaces. The safe way is to write the description as it should be and to take the difference from the vendor's.
- **What recurs is corrected by name.** `"paths"` in the profile gives an address another one, `{"?comp=list": "/{container}?comp=list"}`; the operations of two addresses may be brought to one where their methods differ. An entry that only gives a parameter another name, `{"/orders/{sid}": "/orders/{orderSid}"}`, renames it in the operations too, so that one place has one name. `"parameters"` and `"headers"` merge a correction into each request parameter, or each reply header, of a name: `{"parameters": {"Content-Length": null, "x-ms-meta": {"name": "x-ms-meta-*", "type": "object"}}}` takes the first out wherever it stands and makes the second a family. These three are applied before `"corrections"`, which name the new address. An entry that matches nothing is refused.
- **Two names for one place give two steps** of the chain, as `{name}` beside `{promptName}`: give the parameter one name.
- **Set the names now.** Look at schemas that end in `Schema`, at path parameters such as `userId` (`steps`), at PUT calls that change only what is sent (`operations`: `update`), at pages wrapped in an object (`x-lists: true`) and at each line `a name to look at` that `generate` prints. `"root"` in the profile drops a common prefix such as `/api/public` from every call; `steps` and `x-lists` are still keyed by the full path. A path outside the root is not taken, unless `"outside"` lists a beginning of it, as `["/oauth2"]`; its calls then have all its words. Without that, `generate` and `coverage` list each of its operations as a gap.
- **Give each address its own profile** where a caller chooses the address by itself, as for the host of one index: its own namespace, record and `generate` run. `"also"` joins the files of one. A `generate` without `--description` writes `profile.json` and then each `profile-<name>.json` beside it that names its `"description"`, with `record-<name>.json` as its record.

In the package:

- A body of Swagger 2.0 that `consumes` `*/*` and is no text is sent as JSON; to let the caller name the media type, give its schema the type `string` and the format `binary`.
- A description that is not `Tests/Fixtures/openapi.json`, such as one in YAML, is named in the profile: `"description": "Tests/Fixtures/openapi.yaml"`. `--description` in `generate` and `coverage` goes before it.
- Build with the package's trait `Generator` and without `--skip-update`: `swift package update` leaves openapi out where the trait is off, and an old generator then runs.
- The chain of calls starts at `<Namespace>.Path(api)`, not at the API.
- A call of the chain takes the fields of its query, its headers and its body as one list of arguments: first those it needs, and headers last. Where two of them share a name, it takes each input as a value.
- A multipart body needs the trait `Multipart` of `http-router` and its product `HTTP Router Multipart`; without them the build fails with "no such module".
- A call to a server of its own fails as `unreachable` unless the client is made with `.origin(api, and: <Namespace>.origins)`. Only a test of that request shows it.
- The generator writes `@_exported public import` of the modules of types itself.
- A test of a counted call with `expected: 0` fails: take each number from the first count.
- In a new repository `rule codes readme --write` refuses the README that is there: write `## Left out` and `## Notice` first, and pass `--repository <owner/name>`.

### More than one description

A profile's `"also"` names further descriptions, joined to the first by path and component, and those in Swagger 2.0 by path, definition, parameter and response. One in Swagger 2.0 beside a first in OpenAPI 3 is turned into OpenAPI 3 before anything else, so its corrections and `renames` name the components it then has. Two components of one name agree where they differ only in wording (`description`, `example`, `title`, `x-enum` and the like). Where they differ otherwise, `"renames"` gives the schema of one file another name: `{"renames": {"Tests/Fixtures/oauth.yaml": {"Error": "OAuthError"}}}`. A name that begins with `/` is a path of that file and gives it another: where two files state two operations at one method and address, `{"/import": "/import#merge"}` tells the second apart, and it is still sent to `/import`. Words that only limit a value (`pattern`, `minLength`, `maxLength`, `minimum`, `maximum`, `maxItems`) are no difference either; those of the first are kept. A parameter, header, request body or response of one name that two files state in two ways needs no entry: each file keeps its own.

A method at a path stands once in the whole: two files may each give other methods of one path, and a method both give must agree. Where one of two is wanted, `"fileCorrections"` takes the other out of its file, a merge patch of that file alone, applied before it is joined: `{"fileCorrections": {"Tests/Fixtures/v10.json": {"paths": {"/orders": {"post": null}}}}}`. It is stated for a file of `also`; the description named first takes `"corrections"`.

A description may refer to a component of another file, by a path beside it (`"$ref": "../common/problem.yaml#/components/schemas/Problem"`). The component is then a component of that description under its own name, or, where the description gives that name another value, under the name with the file's name behind it (`Problem_problem`), and with the file's folders before it where that is taken too (`Problem_orders_problem`); `renames` of the file gives a schema of it another name. A reference to a file that is not there is left as it is, for `corrections` to replace; one that is left over is refused where it is used.

Where the reference is a web address, `"copies"` gives the file of the package that holds a copy, by the address without its fragment. Nothing is fetched:

```json
{"copies": {"https://shop.example/models/problem.yaml": "Tests/Fixtures/models/problem.yaml"}}
```

A file that holds its schemas at its root, without `components`, is referred to as `problem.yaml#/Problem`, and each is a schema of that name, or a parameter where it states `name` and `in`.

A further description keeps its own servers: where they differ from the first's, they stand on each of its paths that has none of its own and that no earlier description has.

### A GraphQL schema

A profile's `"graphql"` names a schema in GraphQL's own language, beside a description or in its place. Where there is no description file, the package is written from the schema alone, and `servers` and the like stand in `"corrections"`.

```json
{
  "namespace": "Library",
  "graphql": {
    "schema": "Tests/Fixtures/schema.graphqls",
    "path": "/graphql",
    "scalars": {
      "Moment": {"type": "string", "format": "date-time"},
      "Barcode": {"type": "string", "format": "gtin"}
    }
  },
  "formatTypes": {"gtin": {"type": "GS1.GTIN", "module": "GS1", "json": "GS1_JSON", "form": "GS1_Form"}}
}
```

- `schema`: the file.
- `path`: the address that takes the requests, as one POST with `query`, `operationName` and `variables`. It is an operation of the contract as any other, so authentication, failures and origins are those of the package.
- `scalars`: by the name of a custom scalar, the JSON Schema of its values, with the formats of *Formats* and those of `formatTypes`. A scalar that is not stated is a `JSON` value.

Each field of the query and of the mutation type is a call that takes its arguments, and a closure in which the caller chooses fields. The value has exactly those fields, with their types:

```swift
let reply = try await library.query.book(id: "7") {
    $0.title(language: "nl")
    $0.author { $0.name }
}
let (title, author) = try reply.get()
```

The reply is a `GraphQL.Reply`: `data` and `errors`, which can both be there. `get()` gives the data only where there is no error. The README of `rule-codes/graphql` says how fields are chosen, also on an interface or a union. A field of plain values needs no closure: `library.query.open()`.

- An enumeration keeps a value the schema does not state as `other`. An input is a type with `init`, and one with `@oneOf` is an enumeration.
- A type that has the name of a schema of the description gets `GraphQL` after its name. Where the path has the word `query` or `mutation` too, the step is `graphQuery` or `graphMutation`.
- `types`, `properties` and `formats` hold for the schema as for a description. `formats` also gives one field a type where the schema states only `ID` or `String`, in an input and in a type that is asked for: `{"formats": {"Book": {"barcode": "gtin"}}}`.
- The record holds the names of its fields under `cases` and of its calls under `calls`.
- A deprecated field is marked so, with the vendor's reason. The vendor's descriptions and directives, such as one that names a scope or a limit, are in the file `generate` writes beside the record, `Tests/Fixtures/graphql.md` (`--documentation`).
- The vendor's package takes `graphql` with the trait `Interface` and its product `GraphQL Interface`, in the target of the types and in that of the calls.

Left out, and named by `generate`: subscriptions, which need a connection that stays open. Also left out: more than one field of the root in one request, an argument sent as `null`, and a choice on an interface within a union (`on` takes the types of objects).

### Corrections

A profile's `"corrections"` is merged into the description before anything is read: an object merges member by member, any other value takes the place of the one there, and `null` takes a member out. Where there are further descriptions, a member so taken out is taken out of each before they are joined, so two files that state a left-out member in two ways still join.

So a body that the server takes as one value or as a list, while the description states only the list, is stated as a choice of the two. `"type"` and `"items"` go, and `"oneOf"` comes:

```json
{"corrections": {"components": {"schemas": {"CreateScoresRequest": {
  "type": null,
  "items": null,
  "oneOf": [
    {"$ref": "#/components/schemas/CreateScoreRequest"},
    {"type": "array", "items": {"$ref": "#/components/schemas/CreateScoreRequest"}}
  ]
}}}}}
```

The type is then an enumeration with the cases `createScoreRequest`, `list` and `other`, and a call takes either. Where the description states the list in the operation itself and not as a component, the same members are corrected at `paths`, the path, the method, `requestBody`, `content`, the media type and `schema`.

A `$ref` that points inside a component, such as `#/components/schemas/Order/allOf/0`, is replaced by a copy of what it points at.

Where a correction gives other content to a schema that is a `$ref`, the content takes the place of the reference. Wording beside a reference (`description`, `title`, `x-sensitive`, `xml` and the like) leaves the reference in place, and `nullable` alone beside one is refused, since only the schema it refers to can say that.

A schema that is nothing but an `allOf` of one `$ref`, beside wording, is that reference: so a description can say something about a field without its type being copied there, and a type that holds others of its own kind is written once. An `allOf` of one schema written in place keeps that schema's enumerated values and its format in the same way.

### Addresses

A server of the description that has an `x-name` is a function of the namespace that gives its address, with an argument for each variable; a variable whose default is empty has no default there. A server without `x-name` is not written.

```json
"servers": [{"url": "https://api.{region}.shop.example", "x-name": "origin", "variables": {"region": {"default": "eu"}}}]
```

```swift
Shop.origin(region: "us")     // "https://api.us.shop.example"
```

An operation, or a path, with a server of its own is sent there. Where that server is a fixed address, the call goes to it, and `Shop.origins` lists each. Where it is the description's first server with more before the host, the call puts that before the host of the client's own origin, whatever that is:

```json
"/events": {"get": {"servers": [{"url": "https://stream-api.{region}.shop.example"}]}},
"/jobs": {"get": {"servers": [{"url": "https://{x-account}.api.{region}.shop.example"}],
                  "parameters": [{"name": "X-Account", "in": "header", "required": true}]}}
```

A variable there is a required header of the operation. A client of http-client sends these calls to the prefixed host without more; for a local stand-in, `client.origin(address, prefix: .omitted)` leaves the prefix out.

Where it is another host that shares a variable with the first server's, such as `https://{x-account}.files.{region}.shop.example` beside `https://api.{region}.shop.example`, the call reads the shared names from the client's own host (`HTTP.Target.Host`), and every other variable is a required header of the operation. A server's `x-signing-name` is sent as the header `x-amz-signing-name`, with which the signer of `amazon-signature` signs that call. Any other server that holds a variable is not read, and the call goes to the client's origin.

### An address that is an argument

An operation that states `x-address`, a name, takes its whole address as an argument of that name: an ``IETF.RFC.`3986`.URI`` with the scheme `http` or `https` and a host. The request goes there, whatever the client's origin is; its path and its servers are not sent, and the path only says where the call stands in the chain of calls. It is for an address an earlier reply gave, which no operation of a description states, so a profile adds it in `"corrections"`:

```json
{"corrections": {"paths": {"/orders/replay": {"get": {"x-address": "url",
  "responses": {"200": {"description": "", "content": {"text/event-stream": {"schema": {"$ref": "#/components/schemas/Line"}}}}}}}}}}
```

```swift
for try await line in try await shop.orders.replay.get(url: order.feed) { print(line) }
```

Such an operation takes no path and no query parameter; headers, a body and everything under *Streamed replies* hold for it as for any other. It is offered as no tool and no subcommand, since an address is no thing to leave to a model.

**The client's key goes along only to the client's own origin** (scheme, host and port), or to one the client was told with `origin(_:and:)`. To any other host nothing the client adds is sent: the call asks its transport for `addressed(_:)`, and `HTTP.Client` of http-client gives itself without its preparations. A vendor whose given address needs the key on another host of its own names that host in `and:`.

### Refusals within a success

Some vendors answer a call with status 200 and an error as the body, as Amazon S3 does for `CopyObject`. An operation with `"x-refused-success": true` asks the package's own `Failure.Refusal(withinSuccess: true)` first, in the place of `Failure.refusal`: where that parser takes the reply, the call throws; where it answers `mismatch`, the reply is read as the success it is. The package's failure type declares that initializer. An operation whose reply is empty, and one that streams, does not read the keyword.

### Streamed replies

Where the description offers a reply as `text/event-stream` or as lines of JSON (`application/x-ndjson`, `application/jsonl`, `application/stream+json` and their other spellings, or `application/json;stream=watch` as Kubernetes writes a watch, which is asked for as `application/json`), or as the messages of Amazon's event streams (`application/vnd.amazon.eventstream`), the call with `Stream` after its name gives the parts as they arrive, each of the type the description states:

```swift
let whole = try await openai.chat.completions.create(messages: messages, model: model)
for try await part in try await openai.chat.completions.createStream(messages: messages, model: model) {
    print(part.choices.first?.delta.content ?? "")
}
```

An operation whose only reply is a stream keeps its own name. The result is an `Async.Sequence.Witness` of async-sequence, which says when it throws: at a refusal, a cut, an error in the stream, and a part that does not parse. The request is sent once.

Where a reply that is only a stream declares headers, or more than one success status, the same call with `Reply` after its name gives them before the first part, as for any other reply, and the stream as its `body`:

```swift
let reply = try await shop.watch.getReply()
reply.headers.xShard
for try await line in reply.body { print(line) }
```

Where a stream is offered beside a whole reply, the whole reply gives the headers. A declared `Content-Type` is a header of an Amazon event stream, although the description states that type.

The property `stream` of the request, a flag, is no field of either call: the streamed call sends `true` and the whole one `false`, so a vendor that streams unless told otherwise needs nothing extra. In a query, `false` is sent only where the description's default is `true`.

What the description tells only in prose the profile states in `"streams"`, by operation. Each member may be left out where the description says it:

```json
{"streams": {
  "POST /v1/chat/completions": {"kind": "events", "part": "ChatChunk", "end": "[DONE]", "switch": "stream"},
  "POST /api/chat": {"end": {"done": true}},
  "POST /responses": {"end": {"type": ["response.completed", "response.failed"]}},
  "POST /audio/speech": {"switch": {"stream_format": "sse"}},
  "POST /v1/messages": false
}}
```

- `kind`: `events` (server-sent events), `named` (events whose name and data are the members `event` and `data` of the part; taken by itself where the part's schema requires both), `text` (the same, with the data as the text it is and not as JSON), `lines`, or `bytes` (a reply that is no text at all, such as speech: the call gives `Async.Sequence.Witness<[Byte], Failure>`, each part a chunk as it arrives, with no `part` and no `end`; no vendor states this in a description, so a profile does).
- `part`: the schema of one part.
- `end`: the word that ends the stream, or the property and the value (or values) by which the last part is known. A stream that stops before it is cut and throws. Without `end`, the stream ends where the vendor closes it.
- `switch`: the property that switches the stream on, where it is not `stream`; with a value of its own, the whole call sends nothing.
- `false`: no streamed call is written.

The part of `application/vnd.amazon.eventstream` is a union (`oneOf`) of objects with one required property and no other: the event's name, with the event as its value. The description says with keywords of its own what the media type leaves open:

| Where | Keyword | Meaning |
|---|---|---|
| a property of an event | `"x-event": "payload"` | it is the message's whole payload: the bytes themselves where its format is `byte`, text where it is a string, else a document |
| a property of an event | `"x-event": "header"` | it is the message's header of that name |
| the media type | `"x-parts": "application/xml"` | the documents are XML; without it they are JSON |

An event without `payload` is itself the document. An exception and an error in the stream throw. `end` names the last event as `{"event": "End"}`. The vendor's package then also takes the trait `AmazonEventStream` of http-router, and `XML` where the documents are XML.

A stream whose parts have no type is a gap, which `coverage` lists, and so is a streamed call that the sources do not hold, as `POST /chat (stream)`. That key also names the call in `"operations"`. The vendor's package takes the product `Async Sequence` of async-sequence, and the product `HTTP Router Stream` of http-router with the traits `Stream`, `Interface` and `JSON`.

### Tools and subcommands

With `"arguments": true` in the profile, `generate` writes one more module, `<Namespace> Arguments`, with which the contract is offered as MCP tools and as subcommands, as a hand-written one is:

```swift
import Command_Interface
import Model_Context_Protocol_Interface
import Shop_Arguments

let tools = ModelContextProtocol.Server.Tool.tools(of: api)          // orders_create, orders_list, ...
let command = try Command.Invocation.parse(arguments, of: api, name: "shop")
```

The arguments of a call are one JSON object: each value in the path under the vendor's name for it, and `query`, `headers` and `request`. A part whose fields may all be absent may itself be absent, and in a form `null` removes a value.

```sh
shop orders update --order-id 2 --request '{"note": null}'
```

`generate` names each call it leaves out, with the reason: one that takes a file or bytes, takes or gives XML, gives bytes, or streams. An upload that can do without its files is offered without them. A value that holds others of its own type is read whole, but its shape is not told.

The vendor's package declares the module as a target and a product of its own, so that only who imports it builds it. The target takes `Form JSON` of `form` (trait `JSON`) and `HTTP Router Arguments` of `http-router` (trait `Arguments`).

### Bodies of lines

A request body of a media type of lines of JSON (`application/x-ndjson`, `application/jsonl` and their other spellings) whose schema is a list is written a value to a line, each line ending with a newline, as `HTTP.Body.lines` of http-router. A vendor whose description states `application/json` for such a body states the media type in `"corrections"`.

### Lists in a query

An empty list in a query writes no parameter, the same as no list. So where the two must not be confused, a call refuses an empty list before anything is sent, with `HTTP.Router.Error.refused`, whose refusal names the parameter:

- a list below the `minItems` the description states;
- an empty list, whether or not `minItems` is stated, on a call that deletes or cancels: a `DELETE`, or a call of another method than `GET` whose address or name holds `cancel`, `delete`, `destroy`, `purge`, `remove`, `revoke` or `terminate`. A vendor that reads no filter as everything would otherwise delete or cancel everything.

Leave the list out (`nil`) to send no filter. Only a list that is itself a parameter is checked, not one inside an object of a `deepObject` query. The vendor's package takes `http-router` as for any query.

A list is written once for each value, `tags=a&tags=b`. Where a query parameter, or the `encoding` of a property of a form body, states `"explode": false`, it is `<Namespace>.Joined`, written as one value: `tags=a,b`. A vendor that tells this only in prose is corrected so.

### Shapes the description repeats

Some descriptions write one large object again wherever it is used, and each place then becomes types of its own, which can take a release build hours. With `"shared": true` in the profile, an object, or a choice with an object in it, that stands in more than one place of the JSON bodies becomes one named type in `<Namespace> Types`. Two places hold one shape where they differ only in `description`, `examples` and comments. A request body itself and the members of a choice stay where they are. The type takes the name of the property that holds it, or `<operationId>Reply` for a whole reply, with a number where the name is taken. In the record, and in the profile's `types`, its schema is named by the first place it stands, such as `shared get /v1/orders 200 application/json.lines[]`.

### Fields of one direction

A property a schema states as `readOnly` is only answered, and one stated as `writeOnly` is only sent. With `"directions": true` in the profile no request takes the first and no reply holds the second, also where the property is required. A named schema that is both sent and answered, and holds such a property itself or through another schema, has a second type for requests, with `Request` after its name: `Order` is what a call gives, and `OrderRequest` what it takes. The second is a schema of that name for the profile's `types` and in the record. A schema that is only sent keeps its name. Without `directions` a request asks for each required property, `readOnly` or not.

### Null in a JSON object

A property that may be null and is `nil` is left out. Where the description requires each property of an object that may be null, `nil` is written as `null`, because a vendor may refuse a body without a field it requires. An object that has both kinds leaves out every `nil`. A value of a map or of a list that may be null is optional, `[String: String?]`, and its `nil` is read from and written as `null`.

A request body of `application/merge-patch+json` tells three things apart, since there `null` clears a field. A property that may be null is a `JSON.Change` of `json`: `.kept` leaves it out and is what a call sends for an argument that is not given, `.set(value)` sets it, and `.removed` sends `null`. A property the description requires as well has no default. The same holds for the objects within the body and, as `nil`, for the values of a map; a list is replaced whole, so its elements are written as in any other body.

```swift
try await shop.member("7").update(nickname: .set("Al"), tags: .removed)
```

A named schema that such a body uses beside a reply or another body has a second type, with `Patch` after its name. A body in which nothing may be null is written as any JSON body, and where an operation offers several JSON types, the first one is written.

### Parts of a multipart body

A property of a multipart body that is an object is one part of type `application/json`, held as `<Namespace>.Encoded<Value>`: `meta: .init(.init(note: "hi"))`. A text whose stated encoding is JSON is already JSON: it stays a `String`, sent as it is in a part of that type. Where the description states an encoding for the property, that goes first: a `style` or `explode` gives the bracketed form fields (`meta[note]`), as a vendor that documents them needs; correct the description so where it states nothing and the vendor documents the brackets.

A form-encoded body takes such a part too: a property that is no text and states `"contentType": "application/json"` in the body's `encoding` is sent as one field holding its JSON, and is held as `<Namespace>.Encoded<Value>`.

### Sensitive values

A schema with `"x-sensitive": true` holds a value that may stand in no log, such as a password. The type is written as any other, and the value is read and sent as it is. A type that holds one has a `customMirror` that gives `hidden` in its place, so `print`, `dump`, a string interpolation of the reply and a failed test do not show it. A list, a map or a choice of such values is hidden whole. The value itself, once taken out of its type, prints as any text, and so does a reply that is nothing but the value.

### Versions in the media type

A reply type under `vnd.` is sent as `Accept`, so the server answers in that version. A vendor that puts the version in a type without it, such as `application/shop.order-v5+json`, is stated by `"accepts"`, the types it also takes: `{"accepts": "application/json"}` sends `Accept: application/shop.order-v5+json, application/json` for each JSON reply type whose name holds a dot.

Where a reply is offered in several JSON types whose schemas differ, such as `application/vnd.order.v1+json` and `application/vnd.order.v2+json`, each has its call. The first is that of the operation; a further one is named after its type, as `getOrderV2`, sends that type as `Accept`, and has the key `GET /orders#Accept=application/vnd.order.v2+json`. A version that is sent as well as answered is one call, under its `Content-Type` key, which sends the type as both. A version a vendor's package does not want is removed in `"corrections"`.

### Placeholders

Where GitHub's secret scanner refuses an example key that a vendor prints in its own description, the profile names the place as a JSON pointer in `"placeholders"`, never the value, and `generate` writes `placeholder` there, in the description file itself, before it is committed. It replaces only texts of examples and defaults, refuses a place the generated code depends on, and lists the places in the record; the note of origin beside the file names that they were replaced.

### Names

A name is the vendor's word in Swift form. A word Swift reserves is written in backticks: `self`, `init` and `default` are properties, cases and calls, and a vendor's `String`, `Error`, `Optional`, `JSON` or `Any` is the type `Shop.String` and so on. The generated code beside such a type names Swift's own as `Swift.String`, and a type of another package by its module, as `JSON::JSON`. A type the generator adds for its own use (`Alternatives`, `Change`, `Choices`, `Expandable`, `Indirect`, `Joined`, `Looped`, `Nested`) is written only where it is used, and it takes another name where the vendor has that one.

A name of the profile that is already taken is refused, and the refusal names the operation that holds it. A step's name stands in the place of the path word before the parameter: with `{"/orders/{id}": "order"}` the value is taken by `order(7)`.

An enumeration of texts is a type within the body, the query or the header that holds it. Where many calls take the same one, such as a country, its schema states `"x-named": true` and each place refers to it: it is then one type of the namespace, `Shop.Country` in JSON and `Shop.CountryForm` in a query, a header or a form. Such a type keeps a word the description does not state as `other`, also where the description states only one word. A required property whose one word is not marked so is no argument, and a reply with another word there is unreadable.

Only these words get another name, with `Value` after it:

| Word | Where | Why |
|---|---|---|
| `Type`, `Protocol` | every type | Swift reads `Shop.Type` and `Shop.Protocol` as the metatype, in backticks too |
| `Self` | every type | the code within `Shop`, that of the macros included, would read `Self` as this type |
| `Swift` | every type | the macros write `Swift.String` and the like |
| the namespace's own name | every type | the code within it would read `Shop.Order` as a member of this type |
| `API`, `Path`, `Failure` | the types of the namespace | the root contract, the chain of calls and the package's failure have these names |
| the name of the type around it | a type within a type | the macros name the outer type by that one word |
| `Coder`, `Codec` | a type within a JSON type | `@Coded` declares `Coder`; `Codec` is what `JSON.Coded` calls it |
| `Fields` | a type within a form's type | `@Form` declares it |
| `coder`, `fields`, `markup` | a case of a JSON, form or XML choice | the type has a static member of that name, which codes it |
| `other` | a case of a choice | the case that holds a value the description does not state |
| `call`, `coproduct`, `embedding`, `model`, `offered`, `product`, `structure` | a call, an area | `@Interface` declares `Call`, `Coproduct`, `Embedding`, `Model`, `Offered`, `Product` and `Structure`, and the property `product` |
| `cases`, `folds`, `prisms` | a call, an area | `@Interface` gives `Coproduct` the members `cases`, `folds` and `prisms` |
| `embed` | a call, an area | `@Interface` gives `Embedding` the property `embed` |
| `self`, `type`, `protocol`, `swift`, `interface`, `router` | a call, an area | the type of the call or area would be `Self`, `Type`, `Protocol`, `Swift`, `Interface` or `Router`; `Interface` is the contract's own protocol, and `Router` the router of `HTTP.Routable` |
| `any` | a call | `@Interface` refuses the type `Any` for a call |
| `application`, `failure`, `input`, `output`, `primary`, and for a call `request` | beside a call that has no name of its own, as `run(id)` | `@Interface` then declares `Application`, `Failure`, `Input`, `Output`, `Primary` and `Request` |

An area is a part of the address, as `safety` in `API.Safety`. The rename of a call or an area shows in the contract alone: the chain of calls keeps the word (`safety.cases`), and where the type of a step would be `Self`, `Type`, `Protocol` or `Swift`, that type gets `Step`.

A vendor that states `number` for whole numbers as well names the places of those in the profile's `"integers"`, each a JSON Pointer into the corrected description. The type is then `Int64`, and `size=5` is sent where a `Double` is sent as `size=5.0`, which some servers refuse. A place that holds no `number` is refused, so a list that no longer fits the description is noticed.

```json
{"integers": ["/components/parameters/size/schema", "/components/schemas/Page/properties/total"]}
```

A vendor that states an amount of money as a `number` (often of the format `float`) names the places of those in `"decimals"`, in the same way. The type is then that of a number of the format `decimal`, below, and no digit passes through a `Double`.

Where two of the vendor's words give one name, the one that is spelled so, or else the first, keeps it, and each other gets a number, in the order of the description: `pending` and `pending2`, or `sha256` and `sha256_2`.

A member of a choice (`oneOf`, `anyOf`) that is a named schema has the name of that schema, or the one the profile's `types` gives it. The vendor gives an object written in the choice itself no name, so its case and its type are named from what the description says of it, by the first of these that no other member shares:

1. its `title`: `"title": "Text content"` gives `textContent` and `TextContent`;
2. the fixed value of the property that tells the members apart, which is the discriminator's, or else the one with the most different fixed values: `type: "creation"` gives `creation`;
3. the named schema it extends with `allOf`;
4. a property only it has, a required one first: `subject_digests` gives `subjectDigests`.

Where none of these tells members apart, they share the first name there is, or `object`, and get numbers. A plain value or a list is named by its kind and format, as `text`, `uuid`, `integer` or `textList`; where two are alike, by their titles.

Where the vendor writes the member's name within the choice's own, as `files.WriteMode.add` in `files.WriteMode`, the case has the rest alone, `add`; and so in `files.WriteModeRequest`, a choice named after that one. A member that states nothing but which tags it does not have (`"not": {"enum": [...]}`) is no case of its own: `other` holds such a value, whole.

A profile's `prefixes` gives another beginning to the name of every schema that has the one it states: `{"prefixes": {"team_log_stone_gen.": "team_log."}}` makes `team_log_stone_gen.Event` the type `TeamLogEvent`, and so for each schema the vendor adds. The longest beginning wins, and a name in `types` goes before it.

A profile's `properties` gives a property another name wherever the vendor writes that word, in a body, a query, a header, a family of headers (`X-Meta-*`) and a form: `{"properties": {"IOps": "iops"}}`, where the generator's own name is `iOps`. A type written within the object for that property is named after it, as `Iops`. The text sent and read stays the vendor's.

### The record

`generate` writes the names it gave into `Tests/Fixtures/record.json`, and reads them back the next time:

| Member | Holds |
|---|---|
| `operations` | by method and path, the function of the contract |
| `calls` | by method and path, the call in the chain |
| `types` | by schema, the type; a type for a form has `(Form)` and the like after its schema, one for a merge patch `(Patch)`, and a path parameter that is a choice of plain values has its name in braces |
| `nested` | the types within other types |
| `cases` | by type, the cases of each enumeration, by the vendor's value, and of each choice, by what the member is: its schema, or its kind, as `string(uuid)` or `number[]` |
| `placeholders` | the places of the examples that were replaced |

A recorded type or case keeps its name, whatever the vendor adds beside it. So a member added to a choice changes the name of no other, and a type within a choice keeps the name of its case. Where the vendor's change makes that impossible, as when a value is taken away, `generate` names each change and writes nothing; so it does where an operation, a call or a nested type would get another name. An entry in the profile keeps the name of an operation, a step or a type. Taking the entry out of the record gives the name up, and the vendor's own word is taken where it is free. A record without `cases` takes the present ones.

### Named schemas

A named schema of an object or of a choice has one type for each coding, in `<Namespace> Types`, and every request and reply that refers to it uses that type. JSON keeps the plain name; `Form`, `IndexedForm` (a query with `deepObject`) and `DottedForm` follow the name of a form's type, and `XML` or `JSON` that of a second markup type. A type that contains itself refers to itself through `Indirect`, `Nested` or, in a form, `Looped`. A module of types that holds a form type takes `Form Macros` of `form`.

### XML

A body or a reply in XML has a type as one in JSON has, coded by `XML.Coded` of the package `xml`. JSON is taken where the description offers both. A schema that is read in both gives two types; the second has `XML` or `JSON` after its name.

| The schema's `xml` states | The type |
|---|---|
| `name`, `prefix`, `namespace` | reads and writes the element or attribute of that name |
| `attribute` | reads and writes an attribute |
| an array without `wrapped` | one element for each item, named by the item's `name`, else by the property's |
| an array with `wrapped` | those elements within one of the property's name |
| `x-entries`: `{"name": "entry", "key": "key", "value": "value"}` | a dictionary whose entries are elements; without `name` each entry has the property's name |
| `x-within` on a reply | the outer element in which the reply stands |

A reply whose schema has the format `binary` is given as its bytes, whatever its XML holds.

A property whose `xml` states `nodeType: text`, or in Swagger 2.0 `x-ms-text`, is the element's own text. Where every stated property is an attribute and the schema has `additionalProperties`, the elements are kept by name in `additional`. Beside a stated element they are kept only where the schema of `additionalProperties` has `"xml": {"x-beside": true}`: a vendor's product, say, that has an element for each of its features beside those every product has. Writing one there under the name of a stated element is refused. A schema named in `"records"` is coded as XML where the description speaks XML and no JSON.

A body whose `required` is not `true` is an optional argument, because XML has no empty value as JSON has `{}`. A root without a name (no `name`, and no component that gives one) is a gap. A reply with another root element is refused. Other elements the description does not state are not kept.

### SOAP services

A service described in WSDL 1.1 is named in the profile, and no `--description` is given:

```json
{
  "namespace": "Depot",
  "wsdl": {
    "file": "Tests/Fixtures/depot.wsdl",
    "service": "DepotService",
    "port": "DepotSoap",
    "formats": {"BarcodeType": "gtin"},
    "omitted": ["Trace"],
    "parameters": [
      {"name": "X-Depot-Site", "in": "header", "required": true, "schema": {"type": "string"}},
      {"name": "call", "in": "query", "required": true, "schema": {"type": "string", "const": "{operation}"}}
    ]
  },
  "formatTypes": {"gtin": {"type": "GS1.GeneralSpecificationsStandard.GTIN", "module": "GS1_General_Specifications_Standard",
    "json": "GS1_General_Specifications_Standard_JSON", "form": "GS1_General_Specifications_Standard_Form"}}
}
```

- `file`: the WSDL file. The WSDL files and schemas it takes in by a relative path are read from beside it; one at a web address is not fetched.
- `service` and `port`: needed only where the file has more than one. Without `port`, ports of one port type count as one, and SOAP 1.1 goes before 1.2.
- `formats`: by the name of a simple type, the format of every value of that type, one of those under *Formats* or one that `formatTypes` declares. The format of one property is stated in the profile's own `formats`, by complex type and element.
- `omitted`: the SOAP headers the package leaves out, by the name of their element, of requests and of replies.
- `parameters`: headers and query parameters that the vendor asks of every operation, as OpenAPI writes them. `{operation}` stands for the operation's name.

The file is first turned into an OpenAPI description, so every other entry of the profile holds for it too. An operation's key is `POST /#AddItem`, a complex type is a schema of its name, and `corrections` is merged into that description. An element that has a type of its own within it is a schema of the element's name.

```swift
let depot = Depot.Path(api)
let added = try await depot.addItem(.init(xDepotSite: "nl"), .init(body: .init(item: item), credentials: .init(token: token)))
```

A call takes the element its message states, and gives the element of the reply. Where the binding asks for SOAP headers, the request has a property for each beside `body`. The envelope, the `SOAPAction` header of SOAP 1.1 and the `action` of SOAP 1.2 are written by the route.

`Depot.Fault` is the fault of the service, a `W3C.SOAP.Fault` of w3c-soap whose `detail` has a property for each fault element the operations declare. The package's failure type holds it, and its `refusal` reads it with `Depot.Fault(envelope:)`.

| XML Schema | The type |
|---|---|
| an element that may be absent, may be `nil` by `nillable`, or stands in a choice | an optional property |
| an element that may be repeated, by itself or with the group around it | a list |
| a type that extends another | the properties of both, the base's first |
| text with attributes | a property `value` beside them, or `content` where an attribute has that name |
| an attribute with the name of an element beside it | a property with `Attribute` after its name |
| a simple type with enumerated values | one enumeration of the namespace, named after it (`x-named` in the description) |
| `anyType`, or an element without a type | `XML` |

`generate` and `coverage` name what they do not read, each on a line that begins with `not read`: an operation whose use is `encoded`, whose body is not one element, that has the name of another, or that the service sends unasked; the headers of a reply; the types that stand in for an abstract one, which a message tells by `xsi:type` or by a substitution group; and the text between the elements of mixed content. Three things are left out without a line: the content of a wildcard (`any`, `anyAttribute`), that only one element of a choice may be sent, and facets other than enumerated values.

The vendor's package takes w3c-soap, `xml`, and the trait `XML` of http-router.

### Dotted forms

A form whose media type has `"x-style": "dotted"` is written as the AWS Query protocol does: `Tags.member.1.Key=a`. Its lists follow the schema's `xml`, and count from 1. Where the address holds a query that the form's schema states as constants, as in `/?Action=GetCallerIdentity&Version=2011-06-15`, the form carries it and the address does not.

### Formats

A string whose `format` the description states is a typed value. `byte`, `bytes` (as protoc-gen-openapi writes) and `base64url` (also as `contentEncoding`) are the bytes themselves. `base64url-unpadded` is our name for base64url written without padding, as JOSE writes it: a vendor's description says `base64url` and pads nothing, so a profile's corrections give the property this format. Every other format is `Coder.Text<Value>`, which keeps the text as it was sent (`text`) and gives the value where the text holds one (`value`):

| Format | Value |
|---|---|
| `date-time`, also spelled `dateTime` | ``IETF.RFC.`3339`.DateTime`` |
| `date` | ``IETF.RFC.`3339`.FullDate`` |
| `time` | ``IETF.RFC.`3339`.FullTime`` |
| `uuid` | ``IETF.RFC.`9562`.UUID`` |
| `uri` | ``IETF.RFC.`3986`.URI`` |
| `uri-template` | ``IETF.RFC.`6570`.Template`` |
| `email` | `Email.Address` |
| `hostname` | `Domain` |
| `ipv4` | ``IETF.RFC.`791`.IPv4.Address`` |
| `ipv6` | ``IETF.RFC.`4291`.IPv6.Address`` |
| `decimal` | `Decimal.Format128` |
| `int64` in text | `Int64` |
| `uint64` in text | `UInt64` |
| `currency` | ``ISO.`4217`.Code`` |
| `google-duration` | `Google.ProtocolBuffers.Duration` |
| `google-fieldmask`, also spelled `field-mask` | `Google.ProtocolBuffers.FieldMask` |

For the last two the vendor's package takes google-protocol-buffers with the traits `JSON` and `Form`.

`import <Namespace>` is enough to make, read and compare each of these values:

```swift
import Mem0

let memory = try await mem0.v1.memory(.init(text: "2c4d1f44-4f7b-4b2f-9f6e-7b5b4f5a1234")).get()
memory.createdAt?.text      // the date-time as it was sent
memory.createdAt?.value     // the same as an IETF.RFC.`3339`.DateTime
```

For that the generated modules export the modules of the values their calls take and give, and no others: the type and its coding for a format, `JSON` for a value the description leaves open, http-router's modules for a file and a whole reply, and `Async_Sequence` for a stream.

A string of any other format is a `String`. So is a path parameter that is only part of its segment, or that keeps its slashes.

Why the text is kept: a vendor sends values that break the format its own description states, and one of them must not make a whole reply unreadable. The examples in the descriptions of GitHub, Docker and Mailgun (25 December 2026) break it in 8 of 2,407 date-times and 5 of 13,266 URIs. No example of the other formats breaks it, but those are few (60 emails, 49 dates, 33 templates, 5 UUIDs) or none, which does not show that a vendor never sends one. The date-time type alone would also rewrite 83 valid texts, such as one that ends in `.000Z`. Base64 has no such count, and stays the plain type.

A schema whose `type` names more than one kind beside `null`, as `["string", "number"]`, is a choice of those kinds, as if it stated them with `anyOf`; `integer` beside `number` is a number.

A choice of plain values (texts, numbers, flags) in a path, a query, a header or a form has the type of its schema, as `PointIdForm` with the cases `integer` and `text`. Numbers are read first and free text last. The case `other` holds the text of a value the description does not state, so that one the vendor adds later stays readable. A choice of texts alone, without a format, is a `String`.

An integer is of the type its format states: `uint64` is `UInt64`, `uint` is `UInt`, `uint32` is `UInt32`, `int32` is `Int32` and `int64` is `Int64`, in bodies, queries, paths and headers. An integer without a format, or of another, is an `Int64`.

A property or a case of an enumeration is the vendor's word in Swift form, with a run of capitals as one word: `ARN` is `arn`, `TLSInfo` is `tlsInfo`, `ContainerID` is `containerId`, `PENDING` is `pending`, `IN_PROGRESS` is `inProgress`. The text sent and read stays the vendor's. Where two words would give one name, the recorded case keeps it, then the word that is spelled so, and the others get a number.

A profile's `formatTypes` gives a format of its own a type, with the module that declares it and the modules that code it as JSON and as a form value; the value is `Coder.Text` of it: `{"formatTypes": {"did": {"type": "W3C.DID", "module": "W3C_DID", "json": "W3C_DID_JSON", "form": "W3C_DID_Form"}}}`. The type conforms to `JSON.Coded` and `Form.Coded`. With `"itself": true` the property is that type and not `Coder.Text` of it: the type codes itself and keeps what it needs of the text, such as one that must not be printed.

A profile's `formats` states, by schema and property, the format of a property the description tells only in prose, or `text` where the format it states is wrong: `{"formats": {"Message": {"created_at": "date-time", "link": "text"}}}`.

A number (`"type": "number"`) of the format `decimal` is `JSON.Decimal` of `json` in a JSON body: it is a number there, `100.50` is sent as `100.50`, and `value` gives the `Decimal.Format128`. In a path, a query, a header or a form it is `Coder.Text<Decimal.Format128>`. The vendor's package takes `JSON Decimal` of `json` (trait `Decimal`), and `Form Decimal` of `form` for the second. A number of any other format is a `Double`.

The vendor's package takes the package of each value it uses, and `json` and `form` (for `email`, the package `email`) with the trait of that name, which holds its coding.

## Weekly update

A package whose interface is generated follows its vendor by itself, by the workflow [`update.yml`](https://github.com/rule-codes/.github/blob/main/.github/workflows/update.yml). Once a week it fetches the vendor's files, runs `generate` without arguments (so the profile names a description of another name than `openapi.json`), builds and tests, and pushes what changed. Where a recorded name would change or vanish, or the fetch, `generate`, the build or a test fails, it changes nothing and opens an issue in the package.

The targets follow the size of the vendor's description, so a run can drop or add a numbered one, such as `<Namespace> Types 6`. `generate` removes the folders it no longer writes, and `Package.swift` stays the package's own: where it does not fit, `generate` writes the Swift files and fails with the targets and dependencies to take out or add.

A package joins by holding three things:

- its `<Name> Generator` target, behind the trait `Generator`;
- `Tests/Fixtures/source.json`, a list of `{"url": "https://…", "file": "Tests/Fixtures/…"}`, one for each file it takes from the vendor. With `"unchanged": true` the run stops when the file differs, which suits a licence. Where the vendor's file name changes with each version, `"version": "https://…"` names a file that holds the newest one, and `{version}` in `url` stands for its text. That text is a version name only (letters, digits, `.`, `_`, `+` and `-`, at most 64, no `..`), or the run stops. Where no file holds the newest name, `"pick"` is a jq program that takes it from the JSON at `version`, such as a listing of GitHub's API. Where the package itself writes the name, as in a version header, `"taken"` holds the one it writes and `"writes"` lists the files under `Sources` and `Tests` that do: a new name replaces it in them;
- `.github/workflows/update.yml`, which states the weekly time and the permissions `actions`, `contents` and `issues: write`, and calls the shared workflow.

To try it on a prepared change, start it by hand with a jq filter in `prepared`, which is applied to the first fetched file.

## Traits

- `Command`
- `WSDL`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Editions

Reads descriptions of OpenAPI 3.0 and 3.1, and with the trait `WSDL` those of WSDL 1.1, whose bindings are SOAP 1.1 or 1.2. The names are those of 3.1. A schema of 3.0 keeps its `nullable`; one that writes `exclusiveMaximum` or `exclusiveMinimum` as a Boolean is refused.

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

### OpenAPI_WSDL

- `OpenAPI.WSDL` (struct)
- `OpenAPI.WSDL.Error` (enum)
- `OpenAPI.WSDL.Unread` (struct)
- `OpenAPI.WSDL.Unread.Reason` (enum)

### OpenAPI_Interface

- `OpenAPI.Generator` (struct)
- `OpenAPI.Generator.Coverage` (struct)
- `OpenAPI.Generator.Error` (enum)
- `OpenAPI.Generator.Gap` (struct)
- `OpenAPI.Generator.Gap.Kind` (enum)
- `OpenAPI.Generator.Output` (struct)
- `OpenAPI.Generator.Output.Module` (struct)
- `OpenAPI.Generator.Profile` (struct)
- `OpenAPI.Generator.Profile.Service` (struct)
- `OpenAPI.Generator.Profile.Spelling` (struct)
- `OpenAPI.Generator.Profile.Stream` (struct)
- `OpenAPI.Generator.Profile.Stream.End` (enum)
- `OpenAPI.Generator.Profile.Stream.Kind` (enum)
- `OpenAPI.Generator.Profile.Stream.Mark` (struct)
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
