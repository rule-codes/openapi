#if Compiled
    import Shop
    import Testing

    @Suite struct `Shop User Tests` {}

    extension `Shop User Tests` {

        static let id = "2c4d1f44-4f7b-4b2f-9f6e-7b5b4f5a1234"

        static let sample = Shop.API.Samples.Request.Update(
            at: .init(text: "2026-12-25T10:30:00Z"),
            day: .init(text: "2026-12-25"),
            hour: .init(text: "10:30:00Z"),
            key: .init(text: id),
            link: .init(text: "https://shop.example/a"),
            pattern: .init(text: "https://shop.example/{id}"),
            mail: .init(text: "ada@shop.example"),
            host: .init(text: "shop.example"),
            near: .init(text: "192.0.2.1"),
            far: .init(text: "2001:db8::1"),
            price: .init(text: "1.50"),
            total: .init(text: "42"),
            currency: .init(text: "EUR"),
            language: .init(text: "nl-NL"),
            seal: .init(bytes: [Byte(bitPattern: 102), Byte(bitPattern: 111)]),
            token: .init(bytes: [Byte(bitPattern: 255)]),
            owner: .text(.init(text: id)),
            extra: ["a": 1]
        )

        static func bytes(_ text: String) -> [Byte] { text.utf8.map(Byte.init(bitPattern:)) }

        @Test
        func `each formatted value is made, sent, read from the reply and compared`() async throws {
            let shop = Shop.Path.stub(at: "/v1/samples/\(Self.id)?since=2026-12-25T10:30:00Z", next: "2026-12-26T00:00:00Z")
            let reply = try await shop.sample(.init(text: Self.id)).updateReply(
                since: .init(text: "2026-12-25T10:30:00Z"),
                at: Self.sample.at,
                day: Self.sample.day,
                hour: Self.sample.hour,
                key: Self.sample.key,
                link: Self.sample.link,
                pattern: Self.sample.pattern,
                mail: Self.sample.mail,
                host: Self.sample.host,
                near: Self.sample.near,
                far: Self.sample.far,
                price: Self.sample.price,
                total: Self.sample.total,
                currency: Self.sample.currency,
                language: Self.sample.language,
                seal: Self.sample.seal,
                token: Self.sample.token,
                owner: Self.sample.owner,
                extra: Self.sample.extra,
                xTrace: .init(text: Self.id)
            )
            let body = reply.body
            #expect(reply.status == .ok)
            #expect(reply.headers.xNext.text == "2026-12-26T00:00:00Z" && reply.headers.xNext.value != nil)
            #expect(body.at == Self.sample.at && body.at?.value != nil)
            #expect(body.day == Self.sample.day && body.day?.value != nil)
            #expect(body.hour == Self.sample.hour && body.hour?.value != nil)
            #expect(try body.key?.value == .init(Self.id))
            #expect(body.link == Self.sample.link && body.link?.value != nil)
            #expect(body.pattern == Self.sample.pattern && body.pattern?.value != nil)
            #expect(body.mail == Self.sample.mail && body.mail?.value != nil)
            #expect(try body.host?.value == .init("shop.example"))
            #expect(body.near == Self.sample.near && body.near?.value != nil)
            #expect(body.far == Self.sample.far && body.far?.value != nil)
            #expect(body.price == Self.sample.price && body.price?.value != nil)
            #expect(body.total?.value == 42)
            #expect(body.currency == Self.sample.currency && body.currency?.value != nil)
            #expect(body.language == Self.sample.language && body.language?.value != nil)
            #expect(body.seal?.text == "Zm8=")
            #expect(body.token?.bytes.map(\.bitPattern) == [255])
            #expect(body.owner == .text(.init(text: Self.id)))
            #expect(body.extra == ["a": 1])
        }

        @Test
        func `a value made from its own type is the text of that value`() throws {
            let key = try IETF.RFC.`9562`.UUID(Self.id)
            #expect(try Shop.Sample(key: .init(key)) == Shop.Sample(key: .init(text: Self.id)))
        }

        @Test
        func `a file is made and sent, and its reply holds Base64`() async throws {
            let shop = Shop.Path.stub(at: "/v1/files") { sent in
                Self.bytes(#"{"name":"\#(sent.count > 100 ? "a.txt" : "")","content":"Zm8="}"#)
            }
            let attachment = try await shop.files.create(file: .init(name: "a.txt", content: Self.bytes("fo")), purpose: "batch")
            #expect(attachment == .init(name: "a.txt", content: .init(bytes: Self.bytes("fo"))))
        }

        @Test
        func `the parts of a stream hold formatted values`() async throws {
            let shop = Shop.Path.stub(at: "/v1/samples/\(Self.id)/changes", as: "text/event-stream") { _ in
                Self.bytes("data: {\"key\":\"\(Self.id)\"}\n\ndata: {\"day\":\"2026-12-25\"}\n\n")
            }
            let changes: Async.Sequence.Witness<Shop.Sample, Shop.Failure> = try await shop.sample(.init(text: Self.id)).changes.get()
            var samples: [Shop.Sample] = []
            for try await sample in changes { samples.append(sample) }
            #expect(samples == [.init(key: .init(text: Self.id)), .init(day: .init(text: "2026-12-25"))])
            #expect(samples.first?.key?.value != nil)
        }
    }
#endif
