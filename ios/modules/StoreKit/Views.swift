@_spi(Modules) import Foundation
@_spi(Modules) import SwiftUI

// What SwiftUI has for a shop: goods with a button that buys them, and tasks that listen; plans to choose from are in Plans.swift. How they
// look is ours: nobody has measured it.

public struct RequestReviewAction: Sendable { @MainActor public func callAsFunction() { _noted("StoreKit's sheet that asks for a review isn't shown") } }
public struct PurchaseAction: Sendable { @MainActor @discardableResult public func callAsFunction(_ p: Product, options: Set<Product.PurchaseOption> = []) async throws -> Product.PurchaseResult { try await p.purchase(options: options) }
    @MainActor @discardableResult public func callAsFunction(_ p: AdvancedCommerceProduct, compactJWS: String, options: Set<AdvancedCommerceProduct.PurchaseOption> = []) async throws -> AdvancedCommerceProduct.PurchaseResult { try await p.purchase(compactJWS: compactJWS, options: options) }
}
extension EnvironmentValues {
    public var requestReview: RequestReviewAction { RequestReviewAction() }
    public var displayStoreKitMessage: DisplayMessageAction { DisplayMessageAction() }
    public var purchase: PurchaseAction { PurchaseAction() }
}

struct Hears { var start: ((Product) async -> Void)?, end: ((Product, Result<Product.PurchaseResult, any Error>) async -> Void)?, options: ((Product) async -> Set<Product.PurchaseOption>)? }
private struct HearsKey: EnvironmentKey { static let defaultValue = Hears() }
private struct LookKey: EnvironmentKey { nonisolated(unsafe) static let defaultValue: any ProductViewStyle = AutomaticProductViewStyle() }
extension EnvironmentValues {
    var hears: Hears { get { self[HearsKey.self] } set { self[HearsKey.self] = newValue } }
    fileprivate var goodLook: any ProductViewStyle { get { self[LookKey.self] } set { self[LookKey.self] = newValue } }
}
/// Buys it as the views around say: with an offer, if there is one, that the app's server may have to sign.
@MainActor func buy(_ p: Product, _ h: Hears, _ d: Dress, _ offer: Product.SubscriptionOffer?) async {
    await h.start?(p)
    let r: Result<Product.PurchaseResult, any Error>
    do {
        var all = await h.options?(p) ?? []
        if let s = p.subscription {
            if let offer, offer.type == .promotional { all.formUnion(try await d.signs?(p, s, offer) ?? [.promotionalOffer(id: offer.id ?? "")]) }
            else if let offer, offer.type == .winBack { all.insert(.winBackOffer(offer)) }
            else if let f = d.beginsSigned { all.insert(.introductoryOfferEligibility(compactJWS: try await f(p, s))) }
        }
        r = .success(try await p.purchase(options: all))
    } catch { r = .failure(error) }
    if let end = h.end { await end(p, r) } else if case .success(.success(let t)) = r { if case .verified(let t) = t { Shop.here.all.last { $0.id == t.id }.map { Shop.here.tell($0) } } }
}

// MARK: One good

/// The picture of a good comes from the App Store, and no `.storekit` file has one.
public enum ProductIconPhase { case loading, success(Image), unavailable, failure(any Error); public var promotionalIcon: Image? { if case .success(let i) = self { i } else { nil } }; public var error: (any Error)? { if case .failure(let e) = self { e } else { nil } } }
public struct ProductViewStyleConfiguration {
    public struct Icon: View { let own: AnyView; public var body: some View { own } }
    public let state: Product.TaskState, icon: Icon, hasCurrentEntitlement: Bool, descriptionVisibility: Visibility
    let act: @MainActor () -> Void
    public var product: Product? { if case .success(let p) = state { p } else { nil } }
    @MainActor public func purchase() { act() }
}
@MainActor @preconcurrency public protocol ProductViewStyle { associatedtype Body: View; typealias Configuration = ProductViewStyleConfiguration; @ViewBuilder func makeBody(configuration: Configuration) -> Body }
private struct Price: View {
    let c: ProductViewStyleConfiguration
    var body: some View { if let p = c.product { Button(p.type == .nonConsumable && c.hasCurrentEntitlement ? String(system: "Purchased") : p.displayPrice) { c.purchase() }.buttonStyle(.bordered).buttonBorderShape(.capsule).fontWeight(.semibold).disabled(p.type == .nonConsumable && c.hasCurrentEntitlement) } }
}
private struct Row: View {
    let c: ProductViewStyleConfiguration, icon: CGFloat
    @Environment(\.dress) private var dress
    var body: some View {
        switch c.state {
        case .loading: ProgressView().frame(maxWidth: .infinity)
        case .success(let p): HStack(spacing: 12) { c.icon.frame(maxWidth: icon, maxHeight: icon).overlay { if dress.borders { RoundedRectangle(cornerRadius: icon * 0.225, style: .continuous).strokeBorder(.quaternary, lineWidth: 1) } }; VStack(alignment: .leading, spacing: 2) { Text(verbatim: p.displayName).font(.headline); if dress.describes != .hidden { Text(verbatim: p.description).font(.subheadline).foregroundStyle(.secondary) } }; Spacer(minLength: 0); Price(c: c) }
        default: Label(String(system: "Product Unavailable"), systemImage: "exclamationmark.triangle").foregroundStyle(.secondary)
        }
    }
}
public struct AutomaticProductViewStyle: ProductViewStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Row(c: c, icon: 60) } }
public struct CompactProductViewStyle: ProductViewStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Row(c: c, icon: 40) } }
public struct RegularProductViewStyle: ProductViewStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Row(c: c, icon: 80) } }
public struct LargeProductViewStyle: ProductViewStyle {
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View { if let p = c.product { VStack(spacing: 8) { c.icon; Text(verbatim: p.displayName).font(.title3.bold()); Text(verbatim: p.description).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center); Price(c: c) }.padding() } else { Row(c: c, icon: 80) } }
}
extension ProductViewStyle where Self == AutomaticProductViewStyle { public static var automatic: Self { Self() } }
extension ProductViewStyle where Self == CompactProductViewStyle { public static var compact: Self { Self() } }
extension ProductViewStyle where Self == RegularProductViewStyle { public static var regular: Self { Self() } }
extension ProductViewStyle where Self == LargeProductViewStyle { public static var large: Self { Self() } }

public struct ProductView<Icon: View, PlaceholderIcon: View>: View {
    private let id: String, given: Product?, icon: (ProductIconPhase) -> Icon, waiting: PlaceholderIcon
    @State private var found: Product?
    @State private var looked = false
    @State private var has = false
    @Environment(\.goodLook) private var look
    @Environment(\.hears) private var hears
    @Environment(\.dress) private var dress
    fileprivate init(_ id: String, _ p: Product?, _ i: @escaping (ProductIconPhase) -> Icon, _ w: PlaceholderIcon) { (self.id, given, icon, waiting) = (id, p, i, w) }
    private var state: Product.TaskState { if let p = given ?? found { .success(p) } else { looked ? .unavailable : .loading } }
    public var body: some View {
        AnyView(look.makeBody(configuration: ProductViewStyleConfiguration(state: state, icon: .init(own: given ?? found == nil ? AnyView(waiting) : AnyView(icon(.unavailable))), hasCurrentEntitlement: has, descriptionVisibility: dress.describes, act: { if let p = given ?? found { Task { await buy(p, hears, dress, dress.offer(for: p)); await reads() } } })))
            .task(id: id) { if given == nil { found = try? await Product.products(for: [id]).first }; looked = true; await reads() }
    }
    private func reads() async { has = await Transaction.currentEntitlement(for: id) != nil }
}
extension ProductView {
    public init(id: Product.ID, @ViewBuilder icon: @escaping (ProductIconPhase) -> Icon, @ViewBuilder placeholderIcon: () -> PlaceholderIcon) { self.init(id, nil, icon, placeholderIcon()) }
    public init(_ p: Product, @ViewBuilder icon: @escaping (ProductIconPhase) -> Icon) where PlaceholderIcon == EmptyView { self.init(p.id, p, icon, EmptyView()) }
    public init(id: Product.ID, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: () -> Icon, @ViewBuilder placeholderIcon: () -> PlaceholderIcon) { let i = icon(); self.init(id, nil, { _ in i }, placeholderIcon()) }
    public init(_ p: Product, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: () -> Icon) where PlaceholderIcon == EmptyView { let i = icon(); self.init(p.id, p, { _ in i }, EmptyView()) }
    public init(id: Product.ID, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: () -> Icon) where PlaceholderIcon == AutomaticProductPlaceholderIcon { let i = icon(); self.init(id, nil, { _ in i }, PlaceholderIcon()) }
    public init(_ p: Product, prefersPromotionalIcon: Bool = false) where Icon == EmptyView, PlaceholderIcon == EmptyView { self.init(p.id, p, { _ in EmptyView() }, EmptyView()) }
    public init(id: Product.ID, prefersPromotionalIcon: Bool = false) where Icon == EmptyView, PlaceholderIcon == EmptyView { self.init(id, nil, { _ in EmptyView() }, EmptyView()) }
    public init(_ c: ProductViewStyleConfiguration) where Icon == ProductViewStyleConfiguration.Icon, PlaceholderIcon == ProductViewStyleConfiguration.Icon { self.init(c.product?.id ?? "", c.product, { _ in c.icon }, c.icon) }
}
public struct StoreView<Icon: View, PlaceholderIcon: View>: View {
    private let ids: [String], icon: (Product, ProductIconPhase) -> Icon, waiting: PlaceholderIcon
    @State private var goods: [Product] = []
    @State private var looked = false
    private init(_ i: [String], _ f: @escaping (Product, ProductIconPhase) -> Icon, _ w: PlaceholderIcon) { (ids, icon, waiting) = (i, f, w) }
    public init(ids: some Collection<Product.ID>, @ViewBuilder icon: @escaping (Product, ProductIconPhase) -> Icon, @ViewBuilder placeholderIcon: () -> PlaceholderIcon) { self.init(Array(ids), icon, placeholderIcon()) }
    public init(ids: some Collection<Product.ID>, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: @escaping (Product) -> Icon, @ViewBuilder placeholderIcon: () -> PlaceholderIcon) { self.init(Array(ids), { p, _ in icon(p) }, placeholderIcon()) }
    public init(ids: some Collection<Product.ID>, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: @escaping (Product) -> Icon) where PlaceholderIcon == AutomaticProductPlaceholderIcon { self.init(Array(ids), { p, _ in icon(p) }, PlaceholderIcon()) }
    public init(ids: some Collection<Product.ID>, prefersPromotionalIcon: Bool = false) where Icon == EmptyView, PlaceholderIcon == EmptyView { self.init(Array(ids), { _, _ in EmptyView() }, EmptyView()) }
    public init(products: some Collection<Product>, @ViewBuilder icon: @escaping (Product, ProductIconPhase) -> Icon) where PlaceholderIcon == EmptyView { self.init(products.map(\.id), icon, EmptyView()) }
    public init(products: some Collection<Product>, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: @escaping (Product) -> Icon) where PlaceholderIcon == EmptyView { self.init(products.map(\.id), { p, _ in icon(p) }, EmptyView()) }
    public init(products: some Collection<Product>, prefersPromotionalIcon: Bool = false) where Icon == EmptyView, PlaceholderIcon == EmptyView { self.init(products.map(\.id), { _, _ in EmptyView() }, EmptyView()) }
    public var body: some View {
        ScrollView { VStack(spacing: 16) { ForEach(goods) { p in ProductView(p) { icon(p, $0) } }; Extras() }.padding() }
            .overlay { if goods.isEmpty { if looked { ContentUnavailableView(String(system: "Store Unavailable"), systemImage: "storefront") } else { ProgressView() } } }.task(id: ids) { goods = (try? await Product.products(for: ids)) ?? []; looked = true }
    }
}

// MARK: What a view says of a shop in it

public enum EntitlementTaskState<Value> { case loading, failure(any Error), success(Value); public var value: Value? { if case .success(let v) = self { v } else { nil } }; 
    public func map<T>(_ f: (Value) throws -> T) rethrows -> EntitlementTaskState<T> { switch self { case .loading: .loading; case .failure(let e): .failure(e); case .success(let v): .success(try f(v)) } }
    public func map<T>(_ f: (Value) async throws -> T) async rethrows -> EntitlementTaskState<T> { switch self { case .loading: .loading; case .failure(let e): .failure(e); case .success(let v): .success(try await f(v)) } }
    public func flatMap<T>(_ f: (Value) throws -> EntitlementTaskState<T>) rethrows -> EntitlementTaskState<T> { switch self { case .loading: .loading; case .failure(let e): .failure(e); case .success(let v): try f(v) } }
    public func flatMap<T>(_ f: (Value) async throws -> EntitlementTaskState<T>) async rethrows -> EntitlementTaskState<T> { switch self { case .loading: .loading; case .failure(let e): .failure(e); case .success(let v): try await f(v) } }
}
extension EntitlementTaskState: Sendable where Value: Sendable {}
extension EntitlementTaskState where Value == VerificationResult<Transaction>? { public var transaction: VerificationResult<Transaction>? { value ?? nil } }
extension Product { public enum TaskState: Sendable { case loading, unavailable, success(Product), failure(any Error); public var product: Product? { if case .success(let p) = self { p } else { nil } } }; public enum CollectionTaskState: Sendable { case loading, success([Product], unavailable: [Product.ID]), failure(any Error); public var products: [Product]? { if case .success(let p, _) = self { p } else { nil } } } }
extension View {
    public nonisolated func productViewStyle(_ s: some ProductViewStyle) -> some View { environment(\.goodLook, s) }
    public nonisolated func onInAppPurchaseStart(perform f: ((Product) async -> Void)?) -> some View { transformEnvironment(\.hears) { $0.start = f } }
    public nonisolated func onInAppPurchaseCompletion(perform f: ((Product, Result<Product.PurchaseResult, any Error>) async -> Void)?) -> some View { transformEnvironment(\.hears) { $0.end = f } }
    public nonisolated func inAppPurchaseOptions(_ f: ((Product) async -> Set<Product.PurchaseOption>)?) -> some View { transformEnvironment(\.hears) { $0.options = f } }
    public nonisolated func subscriptionStatusTask(for group: String, priority: TaskPriority = .medium, action: @escaping (EntitlementTaskState<[Product.SubscriptionInfo.Status]>) async -> Void) -> some View {
        task(id: group, priority: priority) { await action(.loading); await action(.success((try? await Product.SubscriptionInfo.status(for: group)) ?? [])); for await s in Product.SubscriptionInfo.Status.updates where s.transaction.unsafePayloadValue.subscriptionGroupID == group { await action(.success([s])) } }
    }
    public nonisolated func currentEntitlementTask(for id: String, priority: TaskPriority = .medium, action: @escaping (EntitlementTaskState<VerificationResult<Transaction>?>) async -> Void) -> some View {
        task(id: id, priority: priority) { await action(.loading); await action(.success(await Transaction.currentEntitlement(for: id))); for await t in Transaction.updates where t.unsafePayloadValue.productID == id { await action(.success(t)) } }
    }
    public nonisolated func storeProductTask(for id: Product.ID, priority: TaskPriority = .medium, action: @escaping (Product.TaskState) async -> Void) -> some View { task(id: id, priority: priority) { await action(.loading); await action((try? await Product.products(for: [id]).first).map { .success($0) } ?? .unavailable) } }
    public nonisolated func storeProductsTask(for ids: some Collection<String> & Equatable & Sendable, priority: TaskPriority = .medium, action: @escaping (Product.CollectionTaskState) async -> Void) -> some View { task(id: Array(ids), priority: priority) { await action(.loading); let all = (try? await Product.products(for: ids)) ?? []; await action(.success(all, unavailable: ids.filter { i in !all.contains { $0.id == i } })) } }
    private nonisolated func asks(_ b: Binding<Bool>, _ what: String) -> some View { onChange(of: b.wrappedValue, initial: true) { _, now in if now { unready(what) } } }
    public nonisolated func manageSubscriptionsSheet(isPresented b: Binding<Bool>) -> some View { asks(b, "the sheet with the subscriptions") }
    public nonisolated func manageSubscriptionsSheet(isPresented b: Binding<Bool>, subscriptionGroupID: String) -> some View { asks(b, "the sheet with the subscriptions") }
    public nonisolated func refundRequestSheet(for: Transaction.ID, isPresented b: Binding<Bool>, onDismiss: ((Result<Transaction.RefundRequestStatus, Transaction.RefundRequestError>) -> Void)? = nil) -> some View { asks(b, "the sheet that asks for money back") }
    public nonisolated func offerCodeRedemption(isPresented b: Binding<Bool>, onCompletion: @escaping (Result<Void, any Error>) -> Void = { _ in }) -> some View { asks(b, "the sheet that takes a code") }
    public nonisolated func offerCodeRedemption(options: Set<RedeemOption>, isPresented b: Binding<Bool>, onCompletion: @escaping (Result<VerificationResult<Transaction>, any Error>) -> Void) -> some View { asks(b, "the sheet that takes a code") }
    public nonisolated func appStoreMerchandising(isPresented b: Binding<Bool>, kind: AppStoreMerchandisingKind, onDismiss: ((Result<AppStoreMerchandisingKind.PresentationResult, any Error>) async -> Void)? = nil) -> some View { asks(b, "the App Store's sheet with bundles") }
    public nonisolated func appStoreOverlay(isPresented: Binding<Bool>, configuration: @escaping () -> SKOverlay.Configuration) -> some View { onChange(of: isPresented.wrappedValue, initial: true) { _, now in if now { _noted("the App Store's card of another app isn't shown") } } }
}
/// What the shop itself would say to somebody: that a price goes up, that a card was refused. It says nothing here.
public struct Message: Hashable, Sendable {
    public struct Reason: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let priceIncreaseConsent = Self(rawValue: 2), generic = Self(rawValue: 1), billingIssue = Self(rawValue: 4), winBackOffer = Self(rawValue: 5); public var localizedDescription: String { [1: "Generic App Store message", 2: "Subscription price increase consent"][rawValue] ?? "Unknown App Store message" } }
    public let reason: Reason
    public struct Messages: AsyncSequence, Sendable { public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Message? { try? await Task.sleep(for: .seconds(1_000_000_000)); return nil } }; public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() } }
    public static var messages: Messages { Messages() }
    @MainActor public func display(in s: UIWindowScene) throws {}
}
public struct DisplayMessageAction: Sendable { @MainActor public func callAsFunction(_ m: Message) throws {} }
