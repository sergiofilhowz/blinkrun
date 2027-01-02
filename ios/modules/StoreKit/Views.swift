@_spi(Modules) import Foundation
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

private struct Hears { var start: ((Product) async -> Void)?, end: ((Product, Result<Product.PurchaseResult, any Error>) async -> Void)?, options: ((Product) async -> Set<Product.PurchaseOption>)? }
private struct HearsKey: EnvironmentKey { static let defaultValue = Hears() }
private struct LookKey: EnvironmentKey { nonisolated(unsafe) static let defaultValue: any ProductViewStyle = AutomaticProductViewStyle() }
private struct ButtonsKey: EnvironmentKey { static let defaultValue: [StoreButtonKind: Visibility] = [:] }
private struct PlanIconKey: EnvironmentKey { static let defaultValue: ((Product, Product.SubscriptionInfo) -> AnyView)? = nil }
/// What is said of a shop's looks
private struct Dress {
    var control: any SubscriptionStoreControlStyle = AutomaticSubscriptionStoreControlStyle(), label = SubscriptionStoreButtonLabel.automatic
    var item: AnyShapeStyle?, shape: AnyShape?, ground: AnyShapeStyle?, policyInk: AnyShapeStyle?, policies: [SubscriptionStorePolicyKind: Policy] = [:], signsIn: (() -> Void)?, describes = true, borders = false
    enum Policy { case url(URL), view(AnyView) }
}
private struct DressKey: EnvironmentKey { nonisolated(unsafe) static let defaultValue = Dress() }
extension EnvironmentValues {
    fileprivate var hears: Hears { get { self[HearsKey.self] } set { self[HearsKey.self] = newValue } }
    fileprivate var goodLook: any ProductViewStyle { get { self[LookKey.self] } set { self[LookKey.self] = newValue } }
    fileprivate var shopButtons: [StoreButtonKind: Visibility] { get { self[ButtonsKey.self] } set { self[ButtonsKey.self] = newValue } }
    fileprivate var dress: Dress { get { self[DressKey.self] } set { self[DressKey.self] = newValue } }
    fileprivate var planIcon: ((Product, Product.SubscriptionInfo) -> AnyView)? { get { self[PlanIconKey.self] } set { self[PlanIconKey.self] = newValue } }
}
@MainActor private func buy(_ p: Product, _ h: Hears) async {
    await h.start?(p)
    let r: Result<Product.PurchaseResult, any Error>
    do { r = .success(try await p.purchase(options: await h.options?(p) ?? [])) } catch { r = .failure(error) }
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
    var body: some View { if let p = c.product { Button(p.type == .nonConsumable && c.hasCurrentEntitlement ? String(system: "Purchased") : p.displayPrice) { c.purchase() }.buttonStyle(.bordered).buttonBorderShape(.capsule).fontWeight(.semibold).disabled(p.type == .nonConsumable && c.hasCurrentEntitlement) } }
}
private struct Row: View {
    let c: ProductViewStyleConfiguration, icon: CGFloat
    @Environment(\.dress) private var dress
    var body: some View {
        switch c.state {
        case .loading: ProgressView().frame(maxWidth: .infinity)
        case .success(let p): HStack(spacing: 12) { c.icon.frame(maxWidth: icon, maxHeight: icon).overlay { if dress.borders { RoundedRectangle(cornerRadius: icon * 0.225, style: .continuous).strokeBorder(.quaternary, lineWidth: 1) } }; VStack(alignment: .leading, spacing: 2) { Text(verbatim: p.displayName).font(.headline); if dress.describes { Text(verbatim: p.description).font(.subheadline).foregroundStyle(.secondary) } }; Spacer(minLength: 0); Price(c: c) }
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
    @Environment(\.dress) private var dress
    var body: some View {
        if buttons[.restorePurchases] == .visible { Button(String(system: "Restore Purchases")) { Task { try? await AppStore.sync() } } }
        if buttons[.redeemCode] == .visible { Button(String(system: "Redeem Code")) { unready("the sheet that takes a code") } }
        if let signsIn = dress.signsIn, buttons[.signIn] != .hidden { Button(String(system: "Already subscribed? Sign In")) { signsIn() } }
        if buttons[.policies] == .visible || !dress.policies.isEmpty && buttons[.policies] != .hidden {
            HStack(spacing: 4) { Policy(kind: .termsOfService, name: String(system: "Terms of Service")); Text(verbatim: String(system: "and")); Policy(kind: .privacyPolicy, name: String(system: "Privacy Policy")) }.font(.footnote).foregroundStyle(dress.policyInk ?? AnyShapeStyle(.secondary))
        }
    }
    private struct Policy: View {
        let kind: SubscriptionStorePolicyKind, name: String
        @State private var shown = false
        @Environment(\.dress) private var dress
        @Environment(\.openURL) private var open
        var body: some View {
            Button(name) { switch dress.policies[kind] { case .url(let u): open(u); case .view: shown = true; case nil: _noted("the \(kind.name) of a shop has no place to go to") } }.buttonStyle(.plain).underline()
                .sheet(isPresented: $shown) { if case .view(let v)? = dress.policies[kind] { v } }
        }
    }
}

// MARK: Plans

public struct SubscriptionStoreView<Content: View>: View {
    private let group: String?, ids: [String], words: Content?
    private var relations = Product.SubscriptionRelationship.all
    @Environment(\.dress) private var dress
    @State private var goods: [Product] = []
    @State private var chosen: String?
    @State private var has: String?
    @Environment(\.shopButtons) private var buttons
    @Environment(\.hears) private var hears
    @Environment(\.planIcon) private var icon
    @Environment(\.dismiss) private var dismiss
    /// Who has a plan may be shown only what is above it, below it or beside it.
    private func isShown(_ p: Product) -> Bool {
        guard let own = goods.first(where: { $0.id == has })?.subscription, let it = p.subscription else { return true }
        return relations.contains(p.id == has ? .current : it.groupLevel < own.groupLevel ? .upgrade : it.groupLevel > own.groupLevel ? .downgrade : .crossgrade)
    }
    private var sold: [Product] { goods.filter(isShown).sorted { $0.subscription?.groupLevel ?? 0 != $1.subscription?.groupLevel ?? 0 ? $0.subscription?.groupLevel ?? 0 < $1.subscription?.groupLevel ?? 0 : $0.price < $1.price } }
    public init(groupID: String, visibleRelationships: Product.SubscriptionRelationship = .all, @ViewBuilder marketingContent: () -> Content) { (group, ids, words, relations) = (groupID, [], marketingContent(), visibleRelationships) }
    public init(groupID: String, visibleRelationships: Product.SubscriptionRelationship = .all) where Content == EmptyView { (group, ids, words, relations) = (groupID, [], nil, visibleRelationships) }
    public init(productIDs: some Collection<Product.ID>, @ViewBuilder marketingContent: () -> Content) { (group, ids, words) = (nil, Array(productIDs), marketingContent()) }
    public init(productIDs: some Collection<Product.ID>) where Content == EmptyView { (group, ids, words) = (nil, Array(productIDs), nil) }
    public init(subscriptions: some Collection<Product>, @ViewBuilder marketingContent: () -> Content) { (group, ids, words) = (nil, subscriptions.map(\.id), marketingContent()) }
    public init(subscriptions: some Collection<Product>) where Content == EmptyView { (group, ids, words) = (nil, subscriptions.map(\.id), nil) }
    public var body: some View {
        VStack(spacing: 16) {
            ScrollView { if let words { words.padding(.top) } else { Text(verbatim: goods.first?.subscription?.groupDisplayName ?? "").font(.title.bold()).padding(.top, 40) } }
            Group {
                if dress.control is ButtonsSubscriptionStoreControlStyle {
                    VStack(spacing: 8) { ForEach(sold) { buys($0, dress.label == .automatic ? .multiline : dress.label) } }
                } else {
                    VStack(spacing: 8) { ForEach(sold) { plan($0) } }
                    if let p = goods.first(where: { $0.id == chosen }) {
                        buys(p, dress.label)
                        Text("Auto-renews for \(pace(p)) until canceled.").font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
            Restore(buttons: buttons)
        }.padding().background { if let g = dress.ground { Rectangle().fill(g).ignoresSafeArea() } }
            .overlay(alignment: .topTrailing) { if buttons[.cancellation] == .visible { Button(String(system: "Close"), systemImage: "xmark") { dismiss() }.labelStyle(.iconOnly).padding() } }
            .task { goods = Shop.here.goods.filter { g in group.map { $0 == g.subscription?.subscriptionGroupID } ?? ids.contains(g.id) }; await reads(); if chosen == nil { chosen = has ?? sold.first?.id } }
    }
    private func pace(_ p: Product) -> String { p.displayPrice + "/" + (p.subscription?.subscriptionPeriod.formatted().replacingOccurrences(of: "1 ", with: "") ?? "") }
    private func buys(_ p: Product, _ l: SubscriptionStoreButtonLabel) -> some View {
        Button { Task { await buy(p, hears); await reads() } } label: {
            Group {
                if has == p.id { Text(verbatim: String(system: "Subscribed")) }
                else if l == .price { Text(verbatim: pace(p)) }
                else if l == .displayName { Text(verbatim: p.displayName) }
                else if l == .multiline { VStack(spacing: 0) { Text(verbatim: p.displayName); Text(verbatim: pace(p)).font(.footnote) } }
                else { Text(verbatim: String(system: "Subscribe")) }
            }.frame(maxWidth: .infinity)
        }.buttonStyle(.borderedProminent).controlSize(.large).disabled(has == p.id)
    }
    private func plan(_ p: Product) -> some View {
        Button { chosen = p.id } label: {
            HStack(spacing: 12) {
                if let icon, let s = p.subscription { icon(p, s) }
                VStack(alignment: .leading, spacing: 2) { Text(verbatim: p.displayName).font(.headline); Text(verbatim: pace(p)).font(.subheadline); if dress.describes { Text(verbatim: p.description).font(.footnote).foregroundStyle(.secondary) } }
                Spacer(minLength: 0)
                Image(systemName: chosen == p.id ? "checkmark.circle.fill" : "circle").foregroundStyle(chosen == p.id ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
            }.padding().background(dress.item ?? AnyShapeStyle(.quaternary.opacity(0.5)), in: dress.shape ?? AnyShape(.rect(cornerRadius: 16)))
        }.buttonStyle(.plain).accessibilityAddTraits(chosen == p.id ? .isSelected : [])
    }
    private func reads() async { has = Shop.here.holds.last { s in goods.contains { $0.id == s.product } }?.product }
}
extension Product { public struct SubscriptionRelationship: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let current = Self(rawValue: 1), upgrade = Self(rawValue: 2), downgrade = Self(rawValue: 4), crossgrade = Self(rawValue: 8), all: Self = [.current, .upgrade, .downgrade, .crossgrade] } }
public struct StoreButtonKind: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), cancellation = Self(name: "cancellation"), policies = Self(name: "policies"), redeemCode = Self(name: "redeemCode"), restorePurchases = Self(name: "restorePurchases"), signIn = Self(name: "signIn") }
public struct SubscriptionStoreButtonLabel: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), action = Self(own: 1), displayName = Self(own: 2), multiline = Self(own: 3), price = Self(own: 4), singleLine = Self(own: 5) }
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
    public nonisolated func inAppPurchaseOptions(_ f: ((Product) async -> Set<Product.PurchaseOption>)?) -> some View { transformEnvironment(\.hears) { $0.options = f } }
    public nonisolated func storeButton(_ v: Visibility, for k: StoreButtonKind...) -> some View { transformEnvironment(\.shopButtons) { for one in k { $0[one] = v } } }
    public nonisolated func subscriptionStoreControlIcon(@ViewBuilder icon f: @escaping (Product, Product.SubscriptionInfo) -> some View) -> some View { environment(\.planIcon) { AnyView(f($0, $1)) } }
    public nonisolated func subscriptionStoreControlStyle(_ s: some SubscriptionStoreControlStyle) -> some View { transformEnvironment(\.dress) { $0.control = s } }
    public nonisolated func subscriptionStoreButtonLabel(_ l: SubscriptionStoreButtonLabel) -> some View { transformEnvironment(\.dress) { $0.label = l } }
    public nonisolated func subscriptionStorePickerItemBackground(_ s: some ShapeStyle) -> some View { transformEnvironment(\.dress) { $0.item = AnyShapeStyle(s) } }
    public nonisolated func subscriptionStorePickerItemBackground(_ s: some ShapeStyle, in f: some Shape) -> some View { transformEnvironment(\.dress) { $0.item = AnyShapeStyle(s); $0.shape = AnyShape(f) } }
    public nonisolated func subscriptionStoreControlBackground(_ s: some ShapeStyle) -> some View { transformEnvironment(\.dress) { $0.ground = AnyShapeStyle(s) } }
    public nonisolated func subscriptionStorePolicyDestination(url: URL, for k: SubscriptionStorePolicyKind) -> some View { transformEnvironment(\.dress) { $0.policies[k] = .url(url) } }
    public nonisolated func subscriptionStorePolicyDestination(for k: SubscriptionStorePolicyKind, @ViewBuilder destination: () -> some View) -> some View { let v = AnyView(destination()); return transformEnvironment(\.dress) { $0.policies[k] = .view(v) } }
    public nonisolated func subscriptionStorePolicyForegroundStyle(_ s: some ShapeStyle) -> some View { transformEnvironment(\.dress) { $0.policyInk = AnyShapeStyle(s) } }
    public nonisolated func subscriptionStoreSignInAction(_ f: (() -> Void)?) -> some View { transformEnvironment(\.dress) { $0.signsIn = f } }
    public nonisolated func productDescription(_ v: Visibility) -> some View { transformEnvironment(\.dress) { $0.describes = v != .hidden } }
    public nonisolated func productIconBorder() -> some View { transformEnvironment(\.dress) { $0.borders = true } }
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
    public nonisolated func appStoreOverlay(isPresented: Binding<Bool>, configuration: @escaping () -> SKOverlay.Configuration) -> some View { onChange(of: isPresented.wrappedValue, initial: true) { _, now in if now { _noted("the App Store's card of another app isn't shown") } } }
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
