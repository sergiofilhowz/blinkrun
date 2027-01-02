import Foundation

// What the app sells and who has bought it. The goods are those of the `.storekit` file that the app's scheme names, as Xcode's own shop
// has them; what was bought is kept with the app, until it is deleted.

/// The file as Xcode writes it.
struct ShopFile: Decodable {
    struct Words: Decodable { let description, displayName, locale: String }
    struct Offer: Decodable { let internalID: String?, referenceName: String?, offerID: String?, displayPrice: String?, paymentMode: String?, subscriptionPeriod: String?, numberOfPeriods: Int? }
    struct Good: Decodable {
        let productID: String, displayPrice: String?, familyShareable: Bool?, localizations: [Words]?, referenceName: String?, type: String, internalID: String?
        let recurringSubscriptionPeriod: String?, subscriptionGroupID: String?, groupNumber: Int?, introductoryOffer: Offer?, adHocOffers: [Offer]?, winbackOffers: [Offer]?, codeOffers: [Offer]?
    }
    struct Group: Decodable { let id: String, name: String?, localizations: [Words]?, subscriptions: [Good]? }
    struct Settings: Decodable { let _storefront: String?, _locale: String? }
    let products: [Good]?, nonRenewingSubscriptions: [Good]?, subscriptionGroups: [Group]?, settings: Settings?
}
/// One that was bought, as it is kept.
@_spi(Modules) public struct Sale: Codable, Sendable {
    public var id: UInt64, original: UInt64, product: String, type: String, group: String?, bought: Date, first: Date, period: String?, many = 1, token: UUID?, finished = false, revoked: Date?, renews = true
    /// Ended before its time
    public var over: Date?
    /// What it was bought with, and until when that counts
    public struct Deal: Codable, Sendable { public var type: Int, id: String?, mode: String, price: String, period: String, until: Date }
    public var deal: Deal?, nonce: UUID? = UUID()
    /// In which of its times it is
    var now: Date { over ?? revoked ?? (renews ? Date() : bought) }
    /// When it ends: a subscription that goes on ends with the time that it is in now.
    public func ends(_ now: Date = Date()) -> Date? {
        if let over { return over }
        guard let period, let p = Product.SubscriptionPeriod(period) else { return nil }
        var end = deal?.until ?? p.after(bought)
        while renews, end <= now { end = p.after(end) }
        return end
    }
}
@_spi(Modules) public final class Shop: @unchecked Sendable {
    public static let here = Shop()
    private let lock = NSRecursiveLock()
    private(set) var file: ShopFile?
    public private(set) var goods: [Product] = []
    private var sales: [Sale] = []
    private var next: UInt64 = 0
    /// Who listens for what is bought elsewhere than where it is asked for
    var ears: [UUID: (Sale) -> Void] = [:]
    private static let place = NSHomeDirectory() + "/Library/.sales"
    /// What a test wants of whoever buys: that it fails, or that somebody is asked who isn't here
    public var fails = false, asks = false
    /// What a purchase fails with, when it does
    public var failure: any Error = SKError(.unknown)
    /// What is wanted and not allowed yet
    public struct Wish: Sendable { public let id: UInt64, product: String, many: Int, token: UUID?, at: Date }
    private var wishes: [Wish] = []
    public var wanted: [Wish] { lock.withLock { wishes } }
    func wish(_ p: Product, many: Int = 1, token: UUID? = nil) { lock.withLock { wishes.append(Wish(id: next, product: p.id, many: many, token: token, at: Date())); next += 1 } }
    /// Somebody said yes, and the app hears of the purchase, or no.
    public func answer(_ id: UInt64, _ yes: Bool) -> Bool {
        guard let w = lock.withLock({ () -> Wish? in let i = wishes.firstIndex { $0.id == id }; return i.map { wishes.remove(at: $0) } }) else { return false }
        if yes, let p = goods.first(where: { $0.id == w.product }) { tell(sells(p, many: w.many, token: w.token)) }
        return true
    }
    private init() {
        file = FileManager.default.contents(atPath: Bundle.main.bundlePath + "/.storekit").flatMap { try? JSONDecoder().decode(ShopFile.self, from: $0) }
        sales = FileManager.default.contents(atPath: Self.place).flatMap { try? JSONDecoder().decode([Sale].self, from: $0) } ?? []
        next = sales.map(\.id).max().map { $0 + 1 } ?? 0
        fill()
    }
    /// Another file's goods, and nothing sold.
    public func open(_ d: Data) throws { let f = try JSONDecoder().decode(ShopFile.self, from: d); lock.withLock { (file, sales, next, fails, asks, wishes) = (f, [], 0, false, false, []); keep(); fill() } }
    private func fill() {
        guard let file else { return }
        goods = (file.products ?? []).map { Product($0, nil, self) } + (file.nonRenewingSubscriptions ?? []).map { Product($0, nil, self) } + (file.subscriptionGroups ?? []).flatMap { g in (g.subscriptions ?? []).map { Product($0, g, self) } }
    }
    /// The words of a good for who uses the app: in the language of the app, or as near as there is.
    static func said(_ all: [ShopFile.Words]?) -> ShopFile.Words? {
        guard let all else { return nil }
        let want = Locale.current.identifier, tongue = Locale.current.language.languageCode?.identifier ?? "en"
        return all.first { $0.locale == want } ?? all.first { $0.locale.hasPrefix(tongue) } ?? all.first { $0.locale.hasPrefix("en") } ?? all.first
    }
    var storefront: String { file?.settings?._storefront ?? "USA" }
    private func keep() { try? JSONEncoder().encode(sales).write(to: URL(fileURLWithPath: Self.place)) }
    public var all: [Sale] { lock.withLock { sales } }
    public func sells(_ p: Product, many: Int = 1, token: UUID? = nil, offer: Product.SubscriptionOffer? = nil, at: Date? = nil, renews: Bool = true) -> Sale {
        lock.withLock {
            let first = p.type == .consumable ? nil : sales.first { $0.product == p.id || $0.group != nil && $0.group == p.subscription?.subscriptionGroupID }
            // What can only be had once isn't bought again.
            if p.type == .nonConsumable, let had = sales.last(where: { $0.product == p.id && $0.revoked == nil }) { return had }
            // Another one of the same group takes the place of what was there.
            if let g = p.subscription?.subscriptionGroupID { for i in sales.indices where sales[i].group == g { sales[i].renews = false; if let e = sales[i].ends(), e > Date() { sales[i].revoked = nil; sales[i].period = nil } } }
            let now = at ?? Date(), deal = offer.map { o in Sale.Deal(type: o.type.bought.rawValue, id: o.id, mode: o.paymentMode == .freeTrial ? "FREE_TRIAL" : o.paymentMode == .payAsYouGo ? "PAY_AS_YOU_GO" : "PAY_UP_FRONT", price: "\(o.price)", period: o.period.code, until: o.after(now)) }
            let s = Sale(id: next, original: first?.original ?? next, product: p.id, type: p.type.rawValue, group: p.subscription?.subscriptionGroupID, bought: now, first: first?.first ?? now, period: p.subscription?.subscriptionPeriod.code, many: many, token: token, renews: renews, deal: deal)
            next += 1
            sales.append(s)
            keep()
            return s
        }
    }
    public func change(_ id: UInt64, _ f: (inout Sale) -> Void) { lock.withLock { if let i = sales.firstIndex(where: { $0.id == id }) { f(&sales[i]); keep() } } }
    public func drop(_ id: UInt64) { lock.withLock { sales.removeAll { $0.id == id }; keep() } }
    public func forget() { lock.withLock { (sales, wishes) = ([], []); keep() } }
    /// What still counts: everything that lasts, and the subscriptions that go on.
    var holds: [Sale] {
        let now = Date()
        return all.filter { s in
            guard s.revoked == nil, s.type != Product.ProductType.consumable.rawValue else { return false }
            if s.group != nil { return s.period != nil && (s.ends(now) ?? now) > now }
            return !all.contains { $0.product == s.product && $0.id > s.id && s.type == Product.ProductType.nonConsumable.rawValue }
        }
    }
    /// Whether nobody has had anything of this group yet
    func first(_ s: Product.SubscriptionInfo) -> Bool { !all.contains { $0.group == s.subscriptionGroupID } }
    public func tell(_ s: Sale) { let all = lock.withLock { Array(ears.values) }; all.forEach { $0(s) } }
}
