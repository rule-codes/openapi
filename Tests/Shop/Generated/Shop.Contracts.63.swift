#if Compiled
    public import Coder
    public import Decimal
    public import Domain
    public import Email
    public import HTTP
    public import HTTP_Router_Reply
    public import IETF_RFC_3339
    public import IETF_RFC_3986
    public import IETF_RFC_4291
    public import IETF_RFC_4648
    public import IETF_RFC_5646
    public import IETF_RFC_6570
    public import IETF_RFC_791
    public import IETF_RFC_9562
    public import ISO_4217
    public import JSON
    public import JSON_Decimal
    public import Shop_Types

    extension Shop.Path {
        public struct Sample: Sendable {
            package let contract: ShopContracts.API
            package let sampleId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>
        }
    }

    extension Shop.Path {
        public func sample(_ sampleId: Coder::Coder.Text<IETF.RFC.`9562`.UUID>) -> Shop.Path.Sample { .init(contract: contract, sampleId: sampleId) }
    }

    extension Shop.Path.Sample {
        public func update(
            since: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>? = nil,
            at: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>? = nil,
            day: Coder::Coder.Text<IETF.RFC.`3339`.FullDate>? = nil,
            hour: Coder::Coder.Text<IETF.RFC.`3339`.FullTime>? = nil,
            key: Coder::Coder.Text<IETF.RFC.`9562`.UUID>? = nil,
            link: Coder::Coder.Text<IETF.RFC.`3986`.URI>? = nil,
            pattern: Coder::Coder.Text<IETF.RFC.`6570`.Template>? = nil,
            mail: Coder::Coder.Text<Email::Email.Address>? = nil,
            host: Coder::Coder.Text<Domain::Domain>? = nil,
            near: Coder::Coder.Text<IETF.RFC.`791`.IPv4.Address>? = nil,
            far: Coder::Coder.Text<IETF.RFC.`4291`.IPv6.Address>? = nil,
            price: Coder::Coder.Text<Decimal::Decimal.Format128>? = nil,
            cost: JSON.Decimal? = nil,
            total: Coder::Coder.Text<Int64>? = nil,
            ceiling: Coder::Coder.Text<UInt64>? = nil,
            currency: Coder::Coder.Text<ISO.`4217`.Code>? = nil,
            language: Coder::Coder.Text<IETF.RFC.`5646`.Tag>? = nil,
            seal: IETF.RFC.`4648`.Base64.Bytes? = nil,
            token: IETF.RFC.`4648`.Base64.URL.Bytes? = nil,
            owner: ShopContracts.API.Samples.Request.Update.Owner? = nil,
            extra: JSON? = nil,
            xTrace: Coder::Coder.Text<IETF.RFC.`9562`.UUID>? = nil
        ) async throws(Shop.Failure) -> Shop.Sample {
            try await self.contract.samples.update(
                sampleId: self.sampleId,
                ShopContracts.API.Samples.Request.UpdateQuery(since: since),
                ShopContracts.API.Samples.Request.UpdateHeaders(xTrace: xTrace),
                ShopContracts.API.Samples.Request.Update(
                    at: at,
                    day: day,
                    hour: hour,
                    key: key,
                    link: link,
                    pattern: pattern,
                    mail: mail,
                    host: host,
                    near: near,
                    far: far,
                    price: price,
                    cost: cost,
                    total: total,
                    ceiling: ceiling,
                    currency: currency,
                    language: language,
                    seal: seal,
                    token: token,
                    owner: owner,
                    extra: extra
                )
            ).body
        }

        public func updateReply(
            since: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>? = nil,
            at: Coder::Coder.Text<IETF.RFC.`3339`.DateTime>? = nil,
            day: Coder::Coder.Text<IETF.RFC.`3339`.FullDate>? = nil,
            hour: Coder::Coder.Text<IETF.RFC.`3339`.FullTime>? = nil,
            key: Coder::Coder.Text<IETF.RFC.`9562`.UUID>? = nil,
            link: Coder::Coder.Text<IETF.RFC.`3986`.URI>? = nil,
            pattern: Coder::Coder.Text<IETF.RFC.`6570`.Template>? = nil,
            mail: Coder::Coder.Text<Email::Email.Address>? = nil,
            host: Coder::Coder.Text<Domain::Domain>? = nil,
            near: Coder::Coder.Text<IETF.RFC.`791`.IPv4.Address>? = nil,
            far: Coder::Coder.Text<IETF.RFC.`4291`.IPv6.Address>? = nil,
            price: Coder::Coder.Text<Decimal::Decimal.Format128>? = nil,
            cost: JSON.Decimal? = nil,
            total: Coder::Coder.Text<Int64>? = nil,
            ceiling: Coder::Coder.Text<UInt64>? = nil,
            currency: Coder::Coder.Text<ISO.`4217`.Code>? = nil,
            language: Coder::Coder.Text<IETF.RFC.`5646`.Tag>? = nil,
            seal: IETF.RFC.`4648`.Base64.Bytes? = nil,
            token: IETF.RFC.`4648`.Base64.URL.Bytes? = nil,
            owner: ShopContracts.API.Samples.Request.Update.Owner? = nil,
            extra: JSON? = nil,
            xTrace: Coder::Coder.Text<IETF.RFC.`9562`.UUID>? = nil
        ) async throws(Shop.Failure) -> HTTP.Reply.Message<ShopContracts.API.Samples.Reply.UpdateHeaders, Shop.Sample> {
            try await self.contract.samples.update(
                sampleId: self.sampleId,
                ShopContracts.API.Samples.Request.UpdateQuery(since: since),
                ShopContracts.API.Samples.Request.UpdateHeaders(xTrace: xTrace),
                ShopContracts.API.Samples.Request.Update(
                    at: at,
                    day: day,
                    hour: hour,
                    key: key,
                    link: link,
                    pattern: pattern,
                    mail: mail,
                    host: host,
                    near: near,
                    far: far,
                    price: price,
                    cost: cost,
                    total: total,
                    ceiling: ceiling,
                    currency: currency,
                    language: language,
                    seal: seal,
                    token: token,
                    owner: owner,
                    extra: extra
                )
            )
        }
    }
#endif
