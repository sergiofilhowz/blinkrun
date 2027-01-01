@_spi(Modules) import SwiftUI

// What SwiftUI has for a shop: goods with a button that buys them, plans to choose from, and tasks that listen. How they look is ours:
// nobody has measured it.

public struct RequestReviewAction: Sendable { @MainActor public func callAsFunction() { _noted("StoreKit's sheet that asks for a review isn't shown") } }
public struct PurchaseAction: Sendable { @MainActor @discardableResult public func callAsFunction(_ p: Product, options: Set<Product.PurchaseOption> = []) async throws -> Product.PurchaseResult { try await p.purchase(options: options) } }
extension EnvironmentValues {
    public var requestReview: RequestReviewAction { RequestReviewAction() }
    public var displayStoreKitMessage: DisplayMessageAction { DisplayMessageAction() }
    public var purchase: PurchaseAction { PurchaseAction() }
}

private struct Hears { var start: ((Product) async -> Void)?, end: ((Product, Result<Product.PurchaseResult, any Error>) async -> Void)?, options: ((Product) -> Set<Product.PurchaseOption>)? }
private struct HearsKey: EnvironmentKey { static let defaultValue = Hears() }
private struct LookKey: EnvironmentKey { nonisolated(unsafe) static let defaultValue: any ProductViewStyle = AutomaticProductViewStyle() }
private struct ButtonsKey: EnvironmentKey { static let defaultValue: [StoreButtonKind: Visibility] = [:] }
private struct PlanIconKey: EnvironmentKey { static let defaultValue: ((Product, Product.SubscriptionInfo) -> AnyView)? = nil }
extension EnvironmentValues {
    fileprivate var hears: Hears { get { self[HearsKey.self] } set { self[HearsKey.self] = newValue } }
    fileprivate var goodLook: any ProductViewStyle { get { self[LookKey.self] } set { self[LookKey.self] = newValue } }
    fileprivate var shopButtons: [StoreButtonKind: Visibility] { get { self[ButtonsKey.self] } set { self[ButtonsKey.self] = newValue } }
    fileprivate var planIcon: ((Product, Product.SubscriptionInfo) -> AnyView)? { get { self[PlanIconKey.self] } set { self[PlanIconKey.self] = newValue } }
}
@MainActor private func buy(_ p: Product, _ h: Hears) async {
    await h.start?(p)
    let r: Result<Product.PurchaseResult, any Error>
    do { r = .success(try await p.purchase(options: h.options?(p) ?? [])) } catch { r = .failure(error) }
    if let end = h.end { await end(p, r) } else if case .success(.success(let t)) = r { if case .verified(let t) = t { Shop.here.all.last { $0.id == t.id }.map { Shop.here.tell($0) } } }
}

// MARK: One good

public struct ProductIconPhase { public enum Own { case loading, success(Image), unavailable, failure(any Error) } }
public struct ProductViewStyleConfiguration {
    public enum State { case loading, unavailable, success(Product), failure(any Error) }
    public struct Icon: View { let own: AnyView; public var body: some View { own } }
    public let state: State, icon: Icon, hasCurrentEntitlement: Bool
    let act: @MainActor () -> Void
    public var product: Product? { if case .success(let p) = state { p } else { nil } }
    @MainActor public func purchase() { act() }
}
@MainActor @preconcurrency public protocol ProductViewStyle { associatedtype Body: View; typealias Configuration = ProductViewStyleConfiguration; @ViewBuilder func makeBody(configuration: Configuration) -> Body }
private struct Price: View {
    let c: ProductViewStyleConfiguration
    var body: some View { if let p = c.product { Button(p.type == .nonConsumable && c.hasCurrentEntitlement ? "Purchased" : p.displayPrice) { c.purchase() }.buttonStyle(.bordered).buttonBorderShape(.capsule).fontWeight(.semibold).disabled(p.type == .nonConsumable && c.hasCurrentEntitlement) } }
}
private struct Row: View {
    let c: ProductViewStyleConfiguration, icon: CGFloat
    var body: some View {
        switch c.state {
        case .loading: ProgressView().frame(maxWidth: .infinity)
        case .success(let p): HStack(spacing: 12) { c.icon.frame(maxWidth: icon, maxHeight: icon); VStack(alignment: .leading, spacing: 2) { Text(verbatim: p.displayName).font(.headline); Text(verbatim: p.description).font(.subheadline).foregroundStyle(.secondary) }; Spacer(minLength: 0); Price(c: c) }
        default: Label("Product Unavailable", systemImage: "exclamationmark.triangle").foregroundStyle(.secondary)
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
    private let id: String, given: Product?, icon: Icon, waiting: PlaceholderIcon
    @State private var found: Product?
    @State private var looked = false
    @State private var has = false
    @Environment(\.goodLook) private var look
    @Environment(\.hears) private var hears
    fileprivate init(_ id: String, _ p: Product?, _ i: Icon, _ w: PlaceholderIcon) { (self.id, given, icon, waiting) = (id, p, i, w) }
    private var state: ProductViewStyleConfiguration.State { if let p = given ?? found { .success(p) } else { looked ? .unavailable : .loading } }
    public var body: some View {
        AnyView(look.makeBody(configuration: ProductViewStyleConfiguration(state: state, icon: .init(own: given ?? found == nil ? AnyView(waiting) : AnyView(icon)), hasCurrentEntitlement: has, act: { if let p = given ?? found { Task { await buy(p, hears); await reads() } } })))
            .task(id: id) { if given == nil { found = try? await Product.products(for: [id]).first }; looked = true; await reads() }
    }
    private func reads() async { has = await Transaction.currentEntitlement(for: id) != nil }
}
extension ProductView {
    public init(id: Product.ID, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: () -> Icon, @ViewBuilder placeholderIcon: () -> PlaceholderIcon) { self.init(id, nil, icon(), placeholderIcon()) }
    public init(_ p: Product, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: () -> Icon) where PlaceholderIcon == EmptyView { self.init(p.id, p, icon(), EmptyView()) }
    public init(id: Product.ID, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: () -> Icon) where PlaceholderIcon == EmptyView { self.init(id, nil, icon(), EmptyView()) }
    public init(_ p: Product, prefersPromotionalIcon: Bool = false) where Icon == EmptyView, PlaceholderIcon == EmptyView { self.init(p.id, p, EmptyView(), EmptyView()) }
    public init(id: Product.ID, prefersPromotionalIcon: Bool = false) where Icon == EmptyView, PlaceholderIcon == EmptyView { self.init(id, nil, EmptyView(), EmptyView()) }
    public init(_ c: ProductViewStyleConfiguration) where Icon == EmptyView, PlaceholderIcon == EmptyView { self.init(c.product?.id ?? "", c.product, EmptyView(), EmptyView()) }
}
public struct StoreView<Icon: View, PlaceholderIcon: View>: View {
    private let ids: [String], icon: (Product) -> Icon
    @State private var goods: [Product] = []
    @Environment(\.shopButtons) private var buttons
    public init(ids: some Collection<Product.ID>, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: @escaping (Product) -> Icon) where PlaceholderIcon == EmptyView { (self.ids, self.icon) = (Array(ids), icon) }
    public init(ids: some Collection<Product.ID>, prefersPromotionalIcon: Bool = false) where Icon == EmptyView, PlaceholderIcon == EmptyView { (self.ids, icon) = (Array(ids), { _ in EmptyView() }) }
    public init(products: some Collection<Product>, prefersPromotionalIcon: Bool = false) where Icon == EmptyView, PlaceholderIcon == EmptyView { (ids, icon) = (products.map(\.id), { _ in EmptyView() }) }
    public var body: some View {
        ScrollView { VStack(spacing: 16) { ForEach(goods) { p in ProductView(p) { icon(p) } }; Restore(buttons: buttons) }.padding() }
            .overlay { if goods.isEmpty { ProgressView() } }.task(id: ids) { goods = (try? await Product.products(for: ids)) ?? [] }
    }
}
private struct Restore: View {
    let buttons: [StoreButtonKind: Visibility]
    var body: some View {
        if buttons[.restorePurchases] == .visible { Button("Restore Purchases") { Task { try? await AppStore.sync() } } }
        if buttons[.redeemCode] == .visible { Button("Redeem Code") { unready("the sheet that takes a code") } }
    }
}

// MARK: Plans

public struct SubscriptionStoreView<Content: View>: View {
    private let group: String?, ids: [String], words: Content?
    @State private var goods: [Product] = []
    @State private var chosen: String?
    @State private var has: String?
    @Environment(\.shopButtons) private var buttons
    @Environment(\.hears) private var hears
    @Environment(\.planIcon) private var icon
    @Environment(\.dismiss) private var dismiss
    private var sold: [Product] { goods.sorted { $0.subscription?.groupLevel ?? 0 != $1.subscription?.groupLevel ?? 0 ? $0.subscription?.groupLevel ?? 0 < $1.subscription?.groupLevel ?? 0 : $0.price < $1.price } }
    public init(groupID: String, visibleRelationships: Product.SubscriptionRelationship = .all, @ViewBuilder marketingContent: () -> Content) { (group, ids, words) = (groupID, [], marketingContent()) }
    public init(groupID: String, visibleRelationships: Product.SubscriptionRelationship = .all) where Content == EmptyView { (group, ids, words) = (groupID, [], nil) }
    public init(productIDs: some Collection<Product.ID>, @ViewBuilder marketingContent: () -> Content) { (group, ids, words) = (nil, Array(productIDs), marketingContent()) }
    public init(productIDs: some Collection<Product.ID>) where Content == EmptyView { (group, ids, words) = (nil, Array(productIDs), nil) }
    public init(subscriptions: some Collection<Product>, @ViewBuilder marketingContent: () -> Content) { (group, ids, words) = (nil, subscriptions.map(\.id), marketingContent()) }
    public init(subscriptions: some Collection<Product>) where Content == EmptyView { (group, ids, words) = (nil, subscriptions.map(\.id), nil) }
    public var body: some View {
        VStack(spacing: 16) {
            ScrollView { if let words { words.padding(.top) } else { Text(verbatim: goods.first?.subscription?.groupDisplayName ?? "").font(.title.bold()).padding(.top, 40) } }
            VStack(spacing: 8) { ForEach(sold) { plan($0) } }
            if let p = goods.first(where: { $0.id == chosen }) {
                Button { Task { await buy(p, hears); await reads() } } label: { Text(has == p.id ? "Subscribed" : "Subscribe").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent).controlSize(.large).disabled(has == p.id)
                Text("Auto-renews for \(p.displayPrice)/\(p.subscription?.subscriptionPeriod.formatted().replacingOccurrences(of: "1 ", with: "") ?? "") until canceled.").font(.footnote).foregroundStyle(.secondary)
            }
            Restore(buttons: buttons)
        }.padding()
            .overlay(alignment: .topTrailing) { if buttons[.cancellation] == .visible { Button("Close", systemImage: "xmark") { dismiss() }.labelStyle(.iconOnly).padding() } }
            .task { goods = Shop.here.goods.filter { g in group.map { $0 == g.subscription?.subscriptionGroupID } ?? ids.contains(g.id) }; await reads(); if chosen == nil { chosen = has ?? sold.first?.id } }
    }
    private func plan(_ p: Product) -> some View {
        Button { chosen = p.id } label: {
            HStack(spacing: 12) {
                if let icon, let s = p.subscription { icon(p, s) }
                VStack(alignment: .leading, spacing: 2) { Text(verbatim: p.displayName).font(.headline); Text(verbatim: p.displayPrice + "/" + (p.subscription?.subscriptionPeriod.formatted().replacingOccurrences(of: "1 ", with: "") ?? "")).font(.subheadline); Text(verbatim: p.description).font(.footnote).foregroundStyle(.secondary) }
                Spacer(minLength: 0)
                Image(systemName: chosen == p.id ? "checkmark.circle.fill" : "circle").foregroundStyle(chosen == p.id ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
            }.padding().background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 16))
        }.buttonStyle(.plain).accessibilityAddTraits(chosen == p.id ? .isSelected : [])
    }
    private func reads() async { has = Shop.here.holds.last { s in goods.contains { $0.id == s.product } }?.product }
}
extension Product { public struct SubscriptionRelationship: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let current = Self(rawValue: 1), upgrade = Self(rawValue: 2), downgrade = Self(rawValue: 4), crossgrade = Self(rawValue: 8), all: Self = [.current, .upgrade, .downgrade, .crossgrade] } }
public struct StoreButtonKind: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), cancellation = Self(name: "cancellation"), policies = Self(name: "policies"), redeemCode = Self(name: "redeemCode"), restorePurchases = Self(name: "restorePurchases"), signIn = Self(name: "signIn") }
public struct SubscriptionStoreButtonLabel: Sendable { public static let automatic = Self(), action = Self(), displayName = Self(), multiline = Self(), price = Self(), singleLine = Self() }
public struct SubscriptionStorePolicyKind: Hashable, Sendable { let name: String; public static let privacyPolicy = Self(name: "privacy"), termsOfService = Self(name: "terms") }
@MainActor @preconcurrency public protocol SubscriptionStoreControlStyle {}
public struct AutomaticSubscriptionStoreControlStyle: SubscriptionStoreControlStyle { public nonisolated init() {} }
public struct ButtonsSubscriptionStoreControlStyle: SubscriptionStoreControlStyle { public nonisolated init() {} }
public struct PickerSubscriptionStoreControlStyle: SubscriptionStoreControlStyle { public nonisolated init() {} }
public struct ProminentPickerSubscriptionStoreControlStyle: SubscriptionStoreControlStyle { public nonisolated init() {} }
public struct CompactPickerSubscriptionStoreControlStyle: SubscriptionStoreControlStyle { public nonisolated init() {} }
extension SubscriptionStoreControlStyle where Self == AutomaticSubscriptionStoreControlStyle { public static var automatic: Self { Self() } }
extension SubscriptionStoreControlStyle where Self == ButtonsSubscriptionStoreControlStyle { public static var buttons: Self { Self() } }
extension SubscriptionStoreControlStyle where Self == PickerSubscriptionStoreControlStyle { public static var picker: Self { Self() } }
extension SubscriptionStoreControlStyle where Self == ProminentPickerSubscriptionStoreControlStyle { public static var prominentPicker: Self { Self() } }
extension SubscriptionStoreControlStyle where Self == CompactPickerSubscriptionStoreControlStyle { public static var compactPicker: Self { Self() } }
extension ContainerBackgroundPlacement { public static let subscriptionStore = Self(named: "subscriptionStore"), subscriptionStoreHeader = Self(named: "subscriptionStoreHeader"), subscriptionStoreFullHeight = Self(named: "subscriptionStoreFullHeight") }

// MARK: What a view says of a shop in it

public enum EntitlementTaskState<Value> { case loading, failure(any Error), success(Value); public var value: Value? { if case .success(let v) = self { v } else { nil } }; 
    public func map<T>(_ f: (Value) async throws -> T) async rethrows -> EntitlementTaskState<T> { switch self { case .loading: .loading; case .failure(let e): .failure(e); case .success(let v): .success(try await f(v)) } }
    public func flatMap<T>(_ f: (Value) async throws -> EntitlementTaskState<T>) async rethrows -> EntitlementTaskState<T> { switch self { case .loading: .loading; case .failure(let e): .failure(e); case .success(let v): try await f(v) } }
}
extension EntitlementTaskState: Sendable where Value: Sendable {}
extension Product { public enum TaskState: Sendable { case loading, unavailable, success(Product), failure(any Error); public var product: Product? { if case .success(let p) = self { p } else { nil } } }; public enum CollectionTaskState: Sendable { case loading, success([Product], unavailable: [Product.ID]), failure(any Error); public var products: [Product]? { if case .success(let p, _) = self { p } else { nil } } } }
extension View {
    public nonisolated func productViewStyle(_ s: some ProductViewStyle) -> some View { environment(\.goodLook, s) }
    public nonisolated func onInAppPurchaseStart(perform f: ((Product) async -> Void)?) -> some View { transformEnvironment(\.hears) { $0.start = f } }
    public nonisolated func onInAppPurchaseCompletion(perform f: ((Product, Result<Product.PurchaseResult, any Error>) async -> Void)?) -> some View { transformEnvironment(\.hears) { $0.end = f } }
    public nonisolated func inAppPurchaseOptions(_ f: ((Product) async -> Set<Product.PurchaseOption>)?) -> some View { self }
    public nonisolated func storeButton(_ v: Visibility, for k: StoreButtonKind...) -> some View { transformEnvironment(\.shopButtons) { for one in k { $0[one] = v } } }
    public nonisolated func subscriptionStoreControlIcon(@ViewBuilder icon f: @escaping (Product, Product.SubscriptionInfo) -> some View) -> some View { environment(\.planIcon) { AnyView(f($0, $1)) } }
    public nonisolated func subscriptionStoreControlStyle(_ s: some SubscriptionStoreControlStyle) -> some View { self }
    public nonisolated func subscriptionStoreButtonLabel(_ l: SubscriptionStoreButtonLabel) -> some View { self }
    public nonisolated func subscriptionStorePickerItemBackground(_ s: some ShapeStyle) -> some View { self }
    public nonisolated func subscriptionStorePickerItemBackground(_ s: some ShapeStyle, in: some Shape) -> some View { self }
    public nonisolated func subscriptionStoreControlBackground(_ s: some ShapeStyle) -> some View { self }
    public nonisolated func subscriptionStorePolicyDestination(url: URL, for k: SubscriptionStorePolicyKind) -> some View { self }
    public nonisolated func subscriptionStorePolicyDestination(for k: SubscriptionStorePolicyKind, @ViewBuilder destination: () -> some View) -> some View { self }
    public nonisolated func subscriptionStorePolicyForegroundStyle(_ s: some ShapeStyle) -> some View { self }
    public nonisolated func subscriptionStoreSignInAction(_ f: (() -> Void)?) -> some View { self }
    public nonisolated func productDescription(_ v: Visibility) -> some View { self }
    public nonisolated func productIconBorder() -> some View { self }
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
    public nonisolated func appStoreOverlay(isPresented: Binding<Bool>, configuration: @escaping () -> SKOverlay.Configuration) -> some View { self }
}
/// What the shop itself would say to somebody: that a price goes up, that a card was refused. It says nothing here.
public struct Message: Hashable, Sendable {
    public struct Reason: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let priceIncreaseConsent = Self(rawValue: 1), generic = Self(rawValue: 0), billingIssue = Self(rawValue: 2), winBackOffer = Self(rawValue: 3) }
    public let reason: Reason
    public struct Messages: AsyncSequence, Sendable { public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Message? { try? await Task.sleep(for: .seconds(1_000_000_000)); return nil } }; public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() } }
    public static var messages: Messages { Messages() }
    @MainActor public func display(in s: UIWindowScene) throws {}
}
public struct DisplayMessageAction: Sendable { @MainActor public func callAsFunction(_ m: Message) throws {} }
