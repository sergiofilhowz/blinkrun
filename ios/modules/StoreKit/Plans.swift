@_spi(Modules) import Foundation
@_spi(Modules) import SwiftUI

// A shop of plans: what an app says stands in it, and how somebody chooses one. The shop shows whatever its style makes of the plans; the
// styles that come with it are made of the same parts that an app's own may use.

// MARK: How a shop looks, by what is said around it

struct Dress {
    var control: any SubscriptionStoreControlStyle = AutomaticSubscriptionStoreControlStyle(), place = SubscriptionStoreControlPlacementKey.automatic, groups: any SubscriptionOptionGroupStyle = AutomaticSubscriptionOptionGroupStyle()
    var label = SubscriptionStoreButtonLabel.automatic, buttons: [StoreButtonKind: Visibility] = [:]
    var item: AnyShapeStyle?, shape: AnyShape?, ground: AnyShapeStyle?, policyInk: AnyShapeStyle?, policyInk2: AnyShapeStyle?, policies: [SubscriptionStorePolicyKind: Policy] = [:], signsIn: (() -> Void)?, describes = Visibility.automatic, borders = false
    var icon: ((Product, Product.SubscriptionInfo) -> AnyView)?
    /// Which offer is wanted of those that somebody may have, and what the app's server says of it
    var offer: ((Product, Product.SubscriptionInfo, [Product.SubscriptionOffer]) -> Product.SubscriptionOffer?)?, signs: ((Product, Product.SubscriptionInfo, Product.SubscriptionOffer) async throws -> Set<Product.PurchaseOption>)?
    var begins: ((Product, Product.SubscriptionInfo) -> Bool)?, beginsSigned: ((Product, Product.SubscriptionInfo) async throws -> String)?
    var terms: ((Product, Product.SubscriptionInfo) -> Product.SubscriptionInfo.PricingTerms?)?
    enum Policy { case url(URL), view(AnyView) }

    /// The offer that a purchase of this will have
    func offer(for p: Product) -> Product.SubscriptionOffer? {
        guard let s = p.subscription else { return nil }
        var all: [Product.SubscriptionOffer] = []
        let isNew = Shop.here.first(s)
        if isNew, begins?(p, s) ?? true, let o = s.introductoryOffer { all.append(o) }
        if !isNew { all += s.promotionalOffers; if !Shop.here.holds.contains(where: { $0.group == s.subscriptionGroupID }) { all += s.winBackOffers } }
        // Without a wish it is the one for who is new, or has left; what only the app's server may give needs to be asked for.
        return offer.map { $0(p, s, all) } ?? all.first { $0.type != .promotional }
    }
    func terms(of p: Product) -> Product.SubscriptionInfo.PricingTerms? { terms.flatMap { f in p.subscription.flatMap { s in f(p, s) ?? s.pricingTerms.first } } }
}
private struct DressKey: EnvironmentKey { nonisolated(unsafe) static let defaultValue = Dress() }
extension EnvironmentValues { var dress: Dress { get { self[DressKey.self] } set { self[DressKey.self] = newValue } } }

public struct SubscriptionStoreControlPlacementKey: Hashable, Sendable {
    let own: Int
    public static var automatic: Self { Self(own: 0) }
    public static var scrollView: Self { Self(own: 1) }
    public static var bottomBar: Self { Self(own: 2) }
    public static var buttonsInBottomBar: Self { Self(own: 3) }
}
/// Where the plans stand: an app's own style may have fewer places than there are.
public protocol SubscriptionStoreControlPlacement: RawRepresentable where RawValue == SubscriptionStoreControlPlacementKey { static var automatic: Self { get } }
public struct AutomaticSubscriptionStoreControlPlacement: SubscriptionStoreControlPlacement, Hashable, Sendable {
    public let rawValue: SubscriptionStoreControlPlacementKey
    public init(rawValue: SubscriptionStoreControlPlacementKey) { self.rawValue = rawValue }
    public static var automatic: Self { Self(rawValue: .automatic) }
    public static var scrollView: Self { Self(rawValue: .scrollView) }
    public static var bottomBar: Self { Self(rawValue: .bottomBar) }
    public static var buttonsInBottomBar: Self { Self(rawValue: .buttonsInBottomBar) }
}
public struct SubscriptionStoreControlBackground: Sendable {
    let own: Int
    public static var automatic: Self { Self(own: 0) }
    public static var gradientMaterial: Self { Self(own: 1) }
    public static var gradientMaterialOnScroll: Self { Self(own: 2) }
    var ink: AnyShapeStyle? { own == 0 ? nil : AnyShapeStyle(.regularMaterial) }
}

// MARK: What a style is given

public struct SubscriptionStoreControlStyleConfiguration {
    public struct Icon: View { let own: AnyView; public var body: some View { own } }
    @dynamicMemberLookup public struct Option: Identifiable, Hashable {
        public static func == (a: Self, b: Self) -> Bool { a.subscription == b.subscription && a.activeOffer == b.activeOffer && a.isHeld == b.isHeld }
        public func hash(into h: inout Hasher) { h.combine(subscription) }
        public let subscription: Product, activeOffer: Product.SubscriptionOffer?, preferredPricingTerms: Product.SubscriptionInfo.PricingTerms?, icon: Icon?
        /// Whether somebody has it, and it goes on
        let isHeld: Bool, buys: @MainActor () -> Void
        public var id: Product.ID { subscription.id }
        @MainActor public func subscribe() { buys() }
        public subscript<T>(dynamicMember k: KeyPath<Product, T>) -> T { subscription[keyPath: k] }
        public subscript<T>(dynamicMember k: KeyPath<Product.SubscriptionInfo, T>) -> T? { subscription.subscription?[keyPath: k] }
        public subscript<T>(dynamicMember k: KeyPath<Product.SubscriptionInfo, T?>) -> T? { subscription.subscription?[keyPath: k] }
    }
    /// A plan among those that one is chosen of
    @dynamicMemberLookup public struct PickerOption: Identifiable, Hashable {
        public static func == (a: Self, b: Self) -> Bool { a.own == b.own && a.isSelected == b.isSelected }
        public func hash(into h: inout Hasher) { h.combine(own); h.combine(isSelected) }
        let own: Option
        public let isSelected: Bool
        public var id: Product.ID { own.id }
        public var subscription: Product { own.subscription }
        public var activeOffer: Product.SubscriptionOffer? { own.activeOffer }
        public var preferredPricingTerms: Product.SubscriptionInfo.PricingTerms? { own.preferredPricingTerms }
        public var icon: Icon? { own.icon }
        public subscript<T>(dynamicMember k: KeyPath<Product, T>) -> T { subscription[keyPath: k] }
        public subscript<T>(dynamicMember k: KeyPath<Product.SubscriptionInfo, T>) -> T? { subscription.subscription?[keyPath: k] }
        public subscript<T>(dynamicMember k: KeyPath<Product.SubscriptionInfo, T?>) -> T? { subscription.subscription?[keyPath: k] }
    }
    public struct Section: Identifiable {
        public struct Header: View { let own: AnyView; public var body: some View { own } }
        public struct Footer: View { let own: AnyView; public var body: some View { own } }
        public let id: Int
        public var header: Header?, footer: Footer?, options: [Option]
    }
    public let sections: [Section], allOptions: [Product], groupDisplayName: String, autoRenewPreference: Product?, descriptionVisibility: Visibility
    public var options: [Option] { sections.flatMap(\.options) }
}

@MainActor @preconcurrency public protocol SubscriptionStoreControlStyle {
    associatedtype Body: View
    associatedtype Placement: SubscriptionStoreControlPlacement = AutomaticSubscriptionStoreControlPlacement
    typealias Configuration = SubscriptionStoreControlStyleConfiguration
    typealias SubscribeButton = SubscriptionStoreButton
    typealias SubscriptionPicker = SubscriptionStorePicker
    typealias SubscriptionPickerOption = SubscriptionStorePickerOption
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
private struct Sections<Plan: View>: View {
    let all: [SubscriptionStoreControlStyleConfiguration.Section], plan: (SubscriptionStoreControlStyleConfiguration.Option) -> Plan
    var body: some View {
        ForEach(all) { s in
            VStack(spacing: 8) {
                if let h = s.header { h.font(.subheadline.weight(.semibold)).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading) }
                ForEach(s.options) { plan($0) }
                if let f = s.footer { f.font(.footnote).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading) }
            }
        }
    }
}
public struct AutomaticSubscriptionStoreControlStyle: SubscriptionStoreControlStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { PickerSubscriptionStoreControlStyle().makeBody(configuration: c) } }
public struct ButtonsSubscriptionStoreControlStyle: SubscriptionStoreControlStyle {
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View { VStack(spacing: 8) { Sections(all: c.sections) { SubscriptionStoreButton($0) } }.transformEnvironment(\.dress) { if $0.label == .automatic { $0.label = .multiline } else if $0.label.words == .action { $0.label = $0.label.displayName } } }
}
public struct PickerSubscriptionStoreControlStyle: SubscriptionStoreControlStyle {
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View { SubscriptionStorePicker(c.options) { Sections(all: c.sections) { SubscriptionStorePickerOption($0) } } confirmation: { SubscriptionStoreButton($0) } }
}
public struct ProminentPickerSubscriptionStoreControlStyle: SubscriptionStoreControlStyle {
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View { SubscriptionStorePicker(c.options) { Sections(all: c.sections) { SubscriptionStorePickerOption($0) { Card(option: $0, isBig: true) } } } confirmation: { SubscriptionStoreButton($0) } }
}
/// The plans beside each other
private struct Row: View {
    let c: SubscriptionStoreControlStyleConfiguration, isBig: Bool, pages: Bool
    var body: some View {
        SubscriptionStorePicker(c.options) {
            if pages { ScrollView(.horizontal) { LazyHStack(spacing: 8) { ForEach(c.options) { o in SubscriptionStorePickerOption(o) { Card(option: $0, isBig: isBig) }.containerRelativeFrame(.horizontal) } }.scrollTargetLayout() }.scrollTargetBehavior(.viewAligned).scrollIndicators(.hidden).fixedSize(horizontal: false, vertical: true) }
            else { HStack(alignment: .top, spacing: 8) { ForEach(c.options) { o in SubscriptionStorePickerOption(o) { Card(option: $0, isSmall: true) } } }.fixedSize(horizontal: false, vertical: true) }
        } confirmation: { SubscriptionStoreButton($0) }
    }
}
public struct CompactPickerSubscriptionStoreControlStyle: SubscriptionStoreControlStyle {
    public typealias Placement = AutomaticSubscriptionStoreControlPlacement
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View { Row(c: c, isBig: false, pages: false) }
}
public struct PagedPickerSubscriptionStoreControlStyle: SubscriptionStoreControlStyle {
    public typealias Placement = AutomaticSubscriptionStoreControlPlacement
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View { Row(c: c, isBig: false, pages: true) }
}
public struct PagedProminentPickerSubscriptionStoreControlStyle: SubscriptionStoreControlStyle {
    public typealias Placement = AutomaticSubscriptionStoreControlPlacement
    public nonisolated init() {}
    public func makeBody(configuration c: Configuration) -> some View { Row(c: c, isBig: true, pages: true) }
}
extension SubscriptionStoreControlStyle where Self == AutomaticSubscriptionStoreControlStyle { public static var automatic: Self { Self() } }
extension SubscriptionStoreControlStyle where Self == ButtonsSubscriptionStoreControlStyle { public static var buttons: Self { Self() } }
extension SubscriptionStoreControlStyle where Self == PickerSubscriptionStoreControlStyle { public static var picker: Self { Self() } }
extension SubscriptionStoreControlStyle where Self == ProminentPickerSubscriptionStoreControlStyle { public static var prominentPicker: Self { Self() } }
extension SubscriptionStoreControlStyle where Self == CompactPickerSubscriptionStoreControlStyle { public static var compactPicker: Self { Self() } }
extension SubscriptionStoreControlStyle where Self == PagedPickerSubscriptionStoreControlStyle { public static var pagedPicker: Self { Self() } }
extension SubscriptionStoreControlStyle where Self == PagedProminentPickerSubscriptionStoreControlStyle { public static var pagedProminentPicker: Self { Self() } }

// MARK: The parts of a style

/// What a plan costs, and what it costs at first
enum Terms {
    static func pace(_ p: Product) -> String { p.displayPrice + "/" + unit(p.subscription?.subscriptionPeriod) }
    private static func unit(_ p: Product.SubscriptionPeriod?) -> String { p.map { $0.value == 1 ? $0.unit.localizedDescription.lowercased() : $0.formatted() } ?? "" }
    private static func time(_ o: Product.SubscriptionOffer) -> String { let p = o.period, n = p.value * max(1, o.periodCount); return "\(n) \(p.unit.localizedDescription.lowercased())" + (n == 1 ? "" : "s") }
    static func first(_ o: Product.SubscriptionOffer, _ p: Product) -> String {
        switch o.paymentMode {
        case .freeTrial: "\(time(o)) free, then \(pace(p))"
        case .payUpFront: "\(o.displayPrice) for \(time(o)), then \(pace(p))"
        default: "\(o.displayPrice)/\(unit(o.period)) for \(time(o)), then \(pace(p))"
        }
    }
}
public struct SubscriptionStoreButton: View {
    private let option: SubscriptionStoreControlStyleConfiguration.Option
    @Environment(\.dress) private var dress
    public init(_ o: SubscriptionStoreControlStyleConfiguration.Option) { option = o }
    public var body: some View {
        let p = option.subscription, l = dress.label, isFree = option.activeOffer?.paymentMode == .freeTrial
        VStack(spacing: 8) {
            Button { option.subscribe() } label: {
                Group {
                    if option.isHeld { Text(verbatim: String(system: "Subscribed")) }
                    else {
                        let pace = option.activeOffer.map { Terms.first($0, p) } ?? Terms.pace(p)
                        VStack(spacing: 0) {
                            Text(verbatim: l.words == .price ? pace : l.words == .displayName || l.words == nil && l.lines == 2 ? p.displayName : String(system: isFree ? "Try It Free" : "Subscribe"))
                            if l.lines == 2, l.words != .price { Text(verbatim: pace).font(.footnote) }
                        }
                    }
                }.frame(maxWidth: .infinity)
            }.buttonStyle(.borderedProminent).controlSize(.large).disabled(option.isHeld)
            if l == .automatic || l == .action, !option.isHeld {
                VStack(spacing: 2) { if let o = option.activeOffer { Text(verbatim: Terms.first(o, p)) }; Text("Auto-renews for \(Terms.pace(p)) until canceled.") }.font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}
/// What is chosen, for the plans that stand in a picker
private struct Choice { var now: SubscriptionStoreControlStyleConfiguration.Option?, take: (SubscriptionStoreControlStyleConfiguration.Option) -> Void = { _ in } }
private struct ChoiceKey: EnvironmentKey { nonisolated(unsafe) static let defaultValue = Choice() }
/// What a picker leaves to the bar below
private struct BarKey: PreferenceKey { static var defaultValue: [AnyView] { [] }; static func reduce(value: inout [AnyView], nextValue: () -> [AnyView]) { value += nextValue() } }
private struct SplitKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    fileprivate var choice: Choice { get { self[ChoiceKey.self] } set { self[ChoiceKey.self] = newValue } }
    fileprivate var isSplit: Bool { get { self[SplitKey.self] } set { self[SplitKey.self] = newValue } }
}
public struct SubscriptionStorePicker<PickerContent: View, ConfirmationContent: View>: View {
    public typealias Option = SubscriptionStoreControlStyleConfiguration.Option
    private let plans: AnyView, confirms: (Option) -> ConfirmationContent, given: Binding<Option?>?, known: [Option]
    @State private var own: Option?
    @Environment(\.isSplit) private var isSplit
    /// Who has one begins with it, and everybody else with the first.
    private var now: Option? { let o = given?.wrappedValue ?? own; return known.first { $0.id == o?.id } ?? o ?? known.first(where: \.isHeld) ?? known.first }
    fileprivate init(_ all: [Option], @ViewBuilder _ plans: () -> PickerContent, @ViewBuilder confirmation: @escaping (Option) -> ConfirmationContent) { (self.plans, confirms, given, known) = (AnyView(plans()), confirmation, nil, all) }
    public init(@ViewBuilder pickerContent: () -> PickerContent, @ViewBuilder confirmation: @escaping (Option) -> ConfirmationContent) { (plans, confirms, given, known) = (AnyView(pickerContent()), confirmation, nil, []) }
    public init(selection: Binding<Option?>, @ViewBuilder pickerContent: () -> PickerContent, @ViewBuilder confirmation: @escaping (Option) -> ConfirmationContent) { (plans, confirms, given, known) = (AnyView(pickerContent()), confirmation, selection, []) }
    public var body: some View {
        let bar = now.map { AnyView(confirms($0)) }
        VStack(spacing: 16) {
            VStack(spacing: 8) { plans }.environment(\.choice, Choice(now: now) { o in if let given { given.wrappedValue = o } else { own = o } })
            if !isSplit, let bar { bar }
        }.preference(key: BarKey.self, value: isSplit ? bar.map { [$0] } ?? [] : [])
    }
}
/// The plans of a configuration, each with what an app shows for it
extension SubscriptionStorePicker {
    private init(_ c: SubscriptionStoreControlStyleConfiguration, _ s: Binding<Option?>?, _ each: @escaping (SubscriptionStoreControlStyleConfiguration.PickerOption) -> PickerContent, _ confirmation: @escaping (Option) -> ConfirmationContent) {
        (plans, confirms, given, known) = (AnyView(Sections(all: c.sections) { SubscriptionStorePickerOption($0, label: each) }), confirmation, s, c.options)
    }
    public init(_ c: SubscriptionStoreControlStyleConfiguration, @ViewBuilder pickerOptionContent: @escaping (SubscriptionStoreControlStyleConfiguration.PickerOption) -> PickerContent, @ViewBuilder confirmation: @escaping (Option) -> ConfirmationContent) { self.init(c, nil, pickerOptionContent, confirmation) }
    public init(_ c: SubscriptionStoreControlStyleConfiguration, selection: Binding<Option?>, @ViewBuilder pickerOptionContent: @escaping (SubscriptionStoreControlStyleConfiguration.PickerOption) -> PickerContent, @ViewBuilder confirmation: @escaping (Option) -> ConfirmationContent) { self.init(c, selection, pickerOptionContent, confirmation) }
}
public struct SubscriptionStorePickerOption<Label: View>: View {
    private let option: SubscriptionStoreControlStyleConfiguration.Option, label: (SubscriptionStoreControlStyleConfiguration.PickerOption) -> Label
    @Environment(\.choice) private var choice
    public init(_ o: SubscriptionStoreControlStyleConfiguration.Option, @ViewBuilder label: @escaping (SubscriptionStoreControlStyleConfiguration.PickerOption) -> Label) { (option, self.label) = (o, label) }
    public init(_ o: SubscriptionStoreControlStyleConfiguration.Option) where Label == AutomaticSubscriptionStorePickerOptionLabel { self.init(o) { Label(option: $0) } }
    public init(_ o: SubscriptionStoreControlStyleConfiguration.PickerOption) where Label == AutomaticSubscriptionStorePickerOptionLabel { self.init(o.own) { Label(option: $0) } }
    public var body: some View {
        let isChosen = choice.now?.id == option.id
        Button { choice.take(option) } label: { label(.init(own: option, isSelected: isChosen)) }.buttonStyle(.plain).accessibilityAddTraits(isChosen ? .isSelected : [])
            .onAppear { if choice.now == nil { choice.take(option) } }
    }
}
public struct AutomaticSubscriptionStorePickerOptionLabel: View { let option: SubscriptionStoreControlStyleConfiguration.PickerOption; public var body: some View { Card(option: option) } }
private struct Card: View {
    let option: SubscriptionStoreControlStyleConfiguration.PickerOption
    var isBig = false, isSmall = false
    @Environment(\.dress) private var dress
    var body: some View {
        let p = option.subscription, ink = option.isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary), shape = dress.shape ?? AnyShape(.rect(cornerRadius: 16))
        let words = VStack(alignment: .leading, spacing: isBig ? 4 : 2) {
            Text(verbatim: p.displayName).font(isBig ? .title3.bold() : .headline)
            Text(verbatim: option.activeOffer.map { Terms.first($0, p) } ?? Terms.pace(p)).font(.subheadline)
            if dress.describes != .hidden, !isSmall, !p.description.isEmpty { Text(verbatim: p.description).font(.footnote).foregroundStyle(.secondary) }
        }
        let mark = Image(systemName: option.isSelected ? "checkmark.circle.fill" : "circle").foregroundStyle(ink)
        Group {
            if isSmall { VStack(alignment: .leading, spacing: 8) { HStack { option.icon; Spacer(minLength: 0); mark }; words }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading) }
            else { HStack(spacing: 12) { option.icon; words; Spacer(minLength: 0); mark } }
        }.padding(isBig ? 20 : 16).background(dress.item ?? AnyShapeStyle(.quaternary.opacity(0.5)), in: shape).overlay { if isBig || isSmall { shape.stroke(option.isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear), lineWidth: 4).clipShape(shape) } }
    }
}

// MARK: What stands in a shop

@MainActor @preconcurrency public protocol StoreContent { associatedtype Body: StoreContent; @StoreContentBuilder var body: Body { get } }
extension Never: StoreContent {}
/// What the content comes to for the plans that there are: they stand in sections, or in groups of which one is chosen first.
private struct Stand {
    struct Part { let header: AnyView?, footer: AnyView?, goods: [Product] }
    struct Group { let label: AnyView, words: AnyView?, stand: Stand; var says: [(inout Dress) -> Void] }
    var parts: [Part] = [], groups: [Group] = [], says: [(inout Dress) -> Void] = []
    static func of(_ goods: [Product]) -> Stand { Stand(parts: [Part(header: nil, footer: nil, goods: goods)]) }
}
/// Content that isn't made of other content
@MainActor private protocol Stocked: StoreContent where Body == Never { func stands(_ goods: [Product], in s: inout Stand) }
extension Stocked { public var body: Never { fatalError() } }
extension StoreContent {
    fileprivate func laid(_ goods: [Product], in s: inout Stand) { if let own = self as? any Stocked { own.stands(goods, in: &s) } else { body.laid(goods, in: &s) } }
    fileprivate func stand(_ goods: [Product]) -> Stand { var s = Stand(); laid(goods, in: &s); return s }
}
private struct Erased: Stocked { let own: any StoreContent; func stands(_ g: [Product], in s: inout Stand) { own.laid(g, in: &s) } }
private struct Said<Content: StoreContent>: Stocked {
    let own: Content, say: (inout Dress) -> Void
    func stands(_ g: [Product], in s: inout Stand) {
        var it = own.stand(g)
        for i in it.groups.indices { it.groups[i].says.append(say) }
        s.parts += it.parts; s.groups += it.groups; s.says += it.says
        if !it.parts.isEmpty { s.says.append(say) }
    }
}
extension StoreContent {
    private nonisolated func said(_ f: @escaping (inout Dress) -> Void) -> some StoreContent { Said(own: self, say: f) }
    public nonisolated func subscriptionStoreControlStyle<S: SubscriptionStoreControlStyle>(_ s: S, placement p: S.Placement = .automatic) -> some StoreContent { said { ($0.control, $0.place) = (s, p.rawValue) } }
    public nonisolated func subscriptionStoreOptionGroupStyle(_ s: some SubscriptionOptionGroupStyle) -> some StoreContent { said { $0.groups = s } }
    public nonisolated func subscriptionStoreButtonLabel(_ l: SubscriptionStoreButtonLabel) -> some StoreContent { said { $0.label = l } }
    public nonisolated func storeButton(_ v: Visibility, for k: StoreButtonKind...) -> some StoreContent { said { for one in k { $0.buttons[one] = v } } }
    public nonisolated func productDescription(_ v: Visibility) -> some StoreContent { said { $0.describes = v } }
    public nonisolated func subscriptionStoreControlBackground(_ b: SubscriptionStoreControlBackground) -> some StoreContent { said { $0.ground = b.ink } }
    public nonisolated func subscriptionStoreControlBackground(_ b: some ShapeStyle) -> some StoreContent { said { $0.ground = AnyShapeStyle(b) } }
    public nonisolated func subscriptionStorePickerItemBackground(_ b: some ShapeStyle) -> some StoreContent { said { $0.item = AnyShapeStyle(b) } }
    public nonisolated func subscriptionStorePickerItemBackground(_ b: some ShapeStyle, in f: some Shape) -> some StoreContent { said { ($0.item, $0.shape) = (AnyShapeStyle(b), AnyShape(f)) } }
    public nonisolated func preferredSubscriptionPricingTerms(_ f: @escaping (Product, SubscriptionInfo) -> SubscriptionInfo.PricingTerms?) -> some StoreContent { said { $0.terms = f } }
}
public struct TupleStoreContent<each Content: StoreContent>: Stocked { let all: (repeat each Content); fileprivate func stands(_ g: [Product], in s: inout Stand) { repeat (each all).laid(g, in: &s) } }
extension Optional: StoreContent where Wrapped: StoreContent {}
extension Optional: Stocked where Wrapped: StoreContent { fileprivate func stands(_ g: [Product], in s: inout Stand) { self?.laid(g, in: &s) } }
extension _ConditionalContent: StoreContent where A: StoreContent, B: StoreContent {}
extension _ConditionalContent: Stocked where A: StoreContent, B: StoreContent { fileprivate func stands(_ g: [Product], in s: inout Stand) { switch storage { case .trueContent(let c): c.laid(g, in: &s); case .falseContent(let c): c.laid(g, in: &s) } } }
@resultBuilder public struct StoreContentBuilder {
    public static func buildExpression<C: StoreContent>(_ c: C) -> C { c }
    public static func buildBlock<each C: StoreContent>(_ c: repeat each C) -> TupleStoreContent<repeat each C> { TupleStoreContent(all: (repeat each c)) }
    public static func buildIf<C: StoreContent>(_ c: C?) -> C? { c }
    public static func buildEither<A: StoreContent, B: StoreContent>(first: A) -> _ConditionalContent<A, B> { _ConditionalContent(.trueContent(first)) }
    public static func buildEither<A: StoreContent, B: StoreContent>(second: B) -> _ConditionalContent<A, B> { _ConditionalContent(.falseContent(second)) }
    public static func buildLimitedAvailability(_ c: any StoreContent) -> some StoreContent { Erased(own: c) }
}
/// What an app says of the content by the type of a view
public struct IdentifiedStoreContent<IdentifiedView: View> {}
public struct SubscriptionStoreContentView<Content: StoreContent>: View { let own: Content; public var body: some View { EmptyView() } }

/// The name of a group that has none of its own: how long its plans last
public struct AutomaticSubscriptionOptionGroupLabel: View { var period: Product.SubscriptionPeriod?, name = ""; public var body: some View { Text(verbatim: period.map { p in p == .monthly ? String(system: "Monthly") : p == .yearly ? String(system: "Yearly") : p == .weekly ? String(system: "Weekly") : p.formatted() } ?? name) } }
public struct SubscriptionOptionGroup<Content: StoreContent, Label: View, MarketingContent: View>: Stocked {
    private let fits: ((Product) -> Bool)?, own: Content?, label: Label, words: MarketingContent?
    private init(_ f: ((Product) -> Bool)?, _ c: Content?, _ l: Label, _ w: MarketingContent?) { (fits, own, label, words) = (f, c, l, w) }
    fileprivate func stands(_ g: [Product], in s: inout Stand) {
        let mine = fits.map { g.filter($0) } ?? g, it = own?.stand(mine) ?? .of(mine)
        if it.parts.allSatisfy(\.goods.isEmpty), it.groups.isEmpty { return }
        let all = it.parts.flatMap(\.goods), times = Set(all.map { $0.subscription?.subscriptionPeriod }), own = label as? AutomaticSubscriptionOptionGroupLabel
        s.groups.append(.init(label: own == nil ? AnyView(label) : AnyView(AutomaticSubscriptionOptionGroupLabel(period: times.count == 1 ? times.first! : nil, name: all.first?.subscription?.groupDisplayName ?? "")), words: words.map { AnyView($0) }, stand: it, says: []))
    }
    public init(@StoreContentBuilder content: () -> Content, @ViewBuilder label: () -> Label, @ViewBuilder marketingContent: () -> MarketingContent) { self.init(nil, content(), label(), marketingContent()) }
    public init(isIncluded: @escaping (Product) -> Bool, @ViewBuilder label: () -> Label, @ViewBuilder marketingContent: () -> MarketingContent) where Content == Never { self.init(isIncluded, nil, label(), marketingContent()) }
}
extension SubscriptionOptionGroup where MarketingContent == AutomaticSubscriptionStoreMarketingContent {
    public init(@StoreContentBuilder content: () -> Content, @ViewBuilder label: () -> Label) { self.init(nil, content(), label(), nil) }
    public init(isIncluded: @escaping (Product) -> Bool, @ViewBuilder label: () -> Label) where Content == Never { self.init(isIncluded, nil, label(), nil) }
}
extension SubscriptionOptionGroup where Label == AutomaticSubscriptionOptionGroupLabel {
    public init(@StoreContentBuilder content: () -> Content, @ViewBuilder marketingContent: () -> MarketingContent) { self.init(nil, content(), Label(period: nil), marketingContent()) }
    public init(isIncluded: @escaping (Product) -> Bool, @ViewBuilder marketingContent: () -> MarketingContent) where Content == Never { self.init(isIncluded, nil, Label(period: nil), marketingContent()) }
}
extension SubscriptionOptionGroup where Label == AutomaticSubscriptionOptionGroupLabel, MarketingContent == AutomaticSubscriptionStoreMarketingContent {
    public init(@StoreContentBuilder content: () -> Content) { self.init(nil, content(), Label(period: nil), nil) }
    public init(isIncluded: @escaping (Product) -> Bool) where Content == Never { self.init(isIncluded, nil, Label(period: nil), nil) }
}
extension SubscriptionOptionGroup where Label == Text {
    public init(_ k: LocalizedStringKey, @StoreContentBuilder content: () -> Content, @ViewBuilder marketingContent: () -> MarketingContent) { self.init(nil, content(), Text(k), marketingContent()) }
    public init(_ k: some StringProtocol, @StoreContentBuilder content: () -> Content, @ViewBuilder marketingContent: () -> MarketingContent) { self.init(nil, content(), Text(k), marketingContent()) }
    public init(_ k: LocalizedStringKey, isIncluded: @escaping (Product) -> Bool, @ViewBuilder marketingContent: () -> MarketingContent) where Content == Never { self.init(isIncluded, nil, Text(k), marketingContent()) }
    public init(_ k: some StringProtocol, isIncluded: @escaping (Product) -> Bool, @ViewBuilder marketingContent: () -> MarketingContent) where Content == Never { self.init(isIncluded, nil, Text(k), marketingContent()) }
}
extension SubscriptionOptionGroup where Label == Text, MarketingContent == AutomaticSubscriptionStoreMarketingContent {
    public init(_ k: LocalizedStringKey, @StoreContentBuilder content: () -> Content) { self.init(nil, content(), Text(k), nil) }
    public init(_ k: some StringProtocol, @StoreContentBuilder content: () -> Content) { self.init(nil, content(), Text(k), nil) }
    public init(_ k: LocalizedStringKey, isIncluded: @escaping (Product) -> Bool) where Content == Never { self.init(isIncluded, nil, Text(k), nil) }
    public init(_ k: some StringProtocol, isIncluded: @escaping (Product) -> Bool) where Content == Never { self.init(isIncluded, nil, Text(k), nil) }
}
/// A group for each thing that a function says of the plans, in the order in which the plans come
public struct SubscriptionOptionGroupSet<GroupID: Hashable, Label: View, MarketingContent: View>: Stocked {
    private let by: (Product) -> GroupID, label: (GroupID) -> Label, words: ((GroupID) -> MarketingContent)?
    public init(idType: GroupID.Type = GroupID.self, groupedBy: @escaping (Product) -> GroupID, @ViewBuilder label: @escaping (GroupID) -> Label, @ViewBuilder marketingContent: @escaping (GroupID) -> MarketingContent) { (by, self.label, words) = (groupedBy, label, marketingContent) }
    public init(idType: GroupID.Type = GroupID.self, groupedBy: @escaping (Product) -> GroupID, @ViewBuilder label: @escaping (GroupID) -> Label) where MarketingContent == AutomaticSubscriptionStoreMarketingContent { (by, self.label, words) = (groupedBy, label, nil) }
    fileprivate func stands(_ g: [Product], in s: inout Stand) {
        var ids: [GroupID] = []
        for p in g { let i = by(p); if !ids.contains(i) { ids.append(i) } }
        for i in ids { s.groups.append(.init(label: AnyView(label(i)), words: words.map { AnyView($0(i)) }, stand: .of(g.filter { by($0) == i }), says: [])) }
    }
}
/// A group for each time that a plan lasts, the shortest first
public struct SubscriptionPeriodGroupSet<Label: View, MarketingContent: View>: Stocked {
    private let label: (Product.SubscriptionPeriod?) -> Label, words: ((Product.SubscriptionPeriod?) -> MarketingContent)?
    public init(@ViewBuilder marketingContent: @escaping (Product.SubscriptionPeriod?) -> MarketingContent, @ViewBuilder label: @escaping (Product.SubscriptionPeriod?) -> Label) { (self.label, words) = (label, marketingContent) }
    public init(@ViewBuilder marketingContent: @escaping (Product.SubscriptionPeriod?) -> MarketingContent) where Label == AutomaticSubscriptionOptionGroupLabel { (label, words) = ({ Label(period: $0) }, marketingContent) }
    public init() where Label == AutomaticSubscriptionOptionGroupLabel, MarketingContent == AutomaticSubscriptionStoreMarketingContent { (label, words) = ({ Label(period: $0) }, nil) }
    fileprivate func stands(_ g: [Product], in s: inout Stand) {
        let start = Date(timeIntervalSinceReferenceDate: 0), all = g.sorted { ($0.subscription?.subscriptionPeriod.after(start) ?? start) < ($1.subscription?.subscriptionPeriod.after(start) ?? start) }
        var it: [Product.SubscriptionPeriod?] = []
        for p in all where !it.contains(p.subscription?.subscriptionPeriod) { it.append(p.subscription?.subscriptionPeriod) }
        for i in it { s.groups.append(.init(label: AnyView(label(i)), words: words.map { AnyView($0(i)) }, stand: .of(g.filter { $0.subscription?.subscriptionPeriod == i }), says: [])) }
    }
}
public struct SubscriptionOptionSection<Header: View, Content: StoreContent, Footer: View>: Stocked {
    private let fits: (Product) -> Bool, header: Header, footer: Footer
    fileprivate func stands(_ g: [Product], in s: inout Stand) {
        let mine = g.filter(fits)
        if !mine.isEmpty { s.parts.append(.init(header: header is EmptyView ? nil : AnyView(header), footer: footer is EmptyView ? nil : AnyView(footer), goods: mine)) }
    }
}
extension SubscriptionOptionSection where Content == Never {
    public init(isIncluded: @escaping (Product) -> Bool, @ViewBuilder header: () -> Header = EmptyView.init, @ViewBuilder footer: () -> Footer = EmptyView.init) { (fits, self.header, self.footer) = (isIncluded, header(), footer()) }
    public init(_ k: LocalizedStringKey, isIncluded: @escaping (Product) -> Bool, @ViewBuilder footer: () -> Footer = EmptyView.init) where Header == Text { (fits, header, self.footer) = (isIncluded, Text(k), footer()) }
    public init(_ k: some StringProtocol, isIncluded: @escaping (Product) -> Bool, @ViewBuilder footer: () -> Footer = EmptyView.init) where Header == Text { (fits, header, self.footer) = (isIncluded, Text(k), footer()) }
}
public protocol SubscriptionOptionGroupStyle {}
public struct AutomaticSubscriptionOptionGroupStyle: SubscriptionOptionGroupStyle { public init() {} }
public struct TabsSubscriptionOptionGroupStyle: SubscriptionOptionGroupStyle { public init() {} }
public struct LinksSubscriptionOptionGroupStyle: SubscriptionOptionGroupStyle { public init() {} }
public struct SubscriptionOptionGroupStyleOutput {}
extension SubscriptionOptionGroupStyle where Self == AutomaticSubscriptionOptionGroupStyle { public static var automatic: Self { Self() } }
extension SubscriptionOptionGroupStyle where Self == TabsSubscriptionOptionGroupStyle { public static var tabs: Self { Self() } }
extension SubscriptionOptionGroupStyle where Self == LinksSubscriptionOptionGroupStyle { public static var links: Self { Self() } }

// MARK: The shop

/// What is said where the app says nothing: whose plans these are
public struct AutomaticSubscriptionStoreMarketingContent: View {
    var name = ""
    public var body: some View { Text(verbatim: name).font(.title.bold()).multilineTextAlignment(.center).padding(.top, 40) }
}
public struct SubscriptionStoreView<Content: View>: View {
    private let group: String?, ids: [String], words: Content?
    private var relations = Product.SubscriptionRelationship.all, content: (([Product]) -> Stand)?
    @State private var goods: [Product] = []
    @State private var has: Sale?
    @Environment(\.dress) private var dress
    @Environment(\.dismiss) private var dismiss
    /// Who has a plan may be shown only what is above it, below it or beside it.
    private func isShown(_ p: Product) -> Bool {
        guard let own = goods.first(where: { $0.id == has?.product })?.subscription, let it = p.subscription else { return true }
        return relations.contains(p.id == has?.product ? .current : it.groupLevel < own.groupLevel ? .upgrade : it.groupLevel > own.groupLevel ? .downgrade : .crossgrade)
    }
    private var sold: [Product] { goods.filter(isShown).sorted { let a = $0.subscription?.groupLevel ?? 0, b = $1.subscription?.groupLevel ?? 0; return a != b ? a < b : $0.price < $1.price } }
    private init(_ g: String?, _ i: [String], _ w: Content?, _ r: Product.SubscriptionRelationship = .all) { (group, ids, words, relations) = (g, i, w, r) }
    public nonisolated init(groupID: String, visibleRelationships r: Product.SubscriptionRelationship = .all, @ViewBuilder marketingContent: () -> Content) { self.init(groupID, [], marketingContent(), r) }
    public nonisolated init(productIDs: some Collection<Product.ID>, @ViewBuilder marketingContent: () -> Content) { self.init(nil, Array(productIDs), marketingContent()) }
    public nonisolated init(subscriptions: some Collection<Product>, @ViewBuilder marketingContent: () -> Content) { self.init(nil, subscriptions.map(\.id), marketingContent()) }
    public var body: some View {
        let sold = sold, name = goods.first?.subscription?.groupDisplayName ?? ""
        Shelf(stand: content?(sold) ?? .of(sold), all: goods, has: has, words: content == nil ? words.map { AnyView($0) } : nil, name: name) { await reads() }
            .backgroundPreferenceValue(_ContainerBackgrounds.self) { all in ZStack { ForEach(all.indices, id: \.self) { i in if all[i].at == .subscriptionStore || all[i].at == .subscriptionStoreFullHeight { all[i].view.ignoresSafeArea() } } } }
            .overlay(alignment: .topTrailing) { if dress.buttons[.cancellation] == .visible { Button(String(system: "Close"), systemImage: "xmark") { dismiss() }.labelStyle(.iconOnly).padding() } }
            .task { goods = Shop.here.goods.filter { g in group.map { $0 == g.subscription?.subscriptionGroupID } ?? ids.contains(g.id) }; await reads() }
    }
    private func reads() async { has = Shop.here.holds.last { s in goods.contains { $0.id == s.product } } }
}
extension SubscriptionStoreView where Content == AutomaticSubscriptionStoreMarketingContent {
    public nonisolated init(groupID: String, visibleRelationships r: Product.SubscriptionRelationship = .all) { self.init(groupID, [], nil, r) }
    public nonisolated init(productIDs: some Collection<Product.ID>) { self.init(nil, Array(productIDs), nil) }
    public nonisolated init(subscriptions: some Collection<Product>) { self.init(nil, subscriptions.map(\.id), nil) }
}
extension SubscriptionStoreView {
    private init<C: StoreContent>(_ g: String?, _ i: [String], _ r: Product.SubscriptionRelationship, of c: C) where Content == SubscriptionStoreContentView<C> { self.init(g, i, nil, r); content = { c.stand($0) } }
    public nonisolated init<C: StoreContent>(groupID: String, visibleRelationships r: Product.SubscriptionRelationship = .all, @StoreContentBuilder content: () -> C) where Content == SubscriptionStoreContentView<C> { self.init(groupID, [], r, of: content()) }
    public nonisolated init<C: StoreContent>(productIDs: some Collection<Product.ID>, @StoreContentBuilder content: () -> C) where Content == SubscriptionStoreContentView<C> { self.init(nil, Array(productIDs), .all, of: content()) }
    public nonisolated init<C: StoreContent>(subscriptions: some Collection<Product>, @StoreContentBuilder content: () -> C) where Content == SubscriptionStoreContentView<C> { self.init(nil, subscriptions.map(\.id), .all, of: content()) }
}
/// A page of it: what the app says above, and below it the plans as the style shows them, or the groups of which one is open
private struct Shelf: View {
    let stand: Stand, all: [Product], has: Sale?, words: AnyView?, name: String
    /// What stands between the words and the plans: the names of the groups, in one of them
    var names: AnyView?
    let bought: () async -> Void
    @Environment(\.dress) private var given
    @Environment(\.hears) private var hears
    @State private var open = 0
    @State private var sheet: Int?
    @State private var bar: [AnyView] = []
    private var dress: Dress { var d = given; for s in stand.says.reversed() { s(&d) }; return d }
    private func options(_ d: Dress) -> SubscriptionStoreControlStyleConfiguration {
        func option(_ p: Product) -> SubscriptionStoreControlStyleConfiguration.Option {
            let o = d.offer(for: p)
            return .init(subscription: p, activeOffer: o, preferredPricingTerms: d.terms(of: p), icon: d.icon.flatMap { f in p.subscription.map { .init(own: f(p, $0)) } }, isHeld: has?.product == p.id && has?.renews == true) { Task { await buy(p, hears, d, o); await bought() } }
        }
        func told(_ v: AnyView?) -> AnyView? { v }
        return .init(sections: stand.parts.enumerated().map { i, s in .init(id: i, header: s.header.map { .init(own: $0) }, footer: s.footer.map { .init(own: $0) }, options: s.goods.map(option)) }, allOptions: all, groupDisplayName: name, autoRenewPreference: has?.renews == true ? all.first { $0.id == has?.product } : nil, descriptionVisibility: d.describes)
    }
    private func page(_ i: Int, _ names: AnyView?) -> AnyView {
        let g = stand.groups[i]
        return AnyView(Shelf(stand: g.stand, all: all, has: has, words: g.words ?? words, name: name, names: names, bought: bought).id(i).transformEnvironment(\.dress) { d in for s in g.says.reversed() { s(&d) } })
    }
    var body: some View {
        let d = dress, links = d.groups is LinksSubscriptionOptionGroupStyle
        if !links, stand.parts.isEmpty, !stand.groups.isEmpty {
            // The groups take turns on one page.
            page(min(open, stand.groups.count - 1), AnyView(VStack(spacing: 12) { names; Picker(selection: $open) { ForEach(stand.groups.indices, id: \.self) { i in stand.groups[i].label.tag(i) } } label: { EmptyView() }.pickerStyle(.segmented).labelsHidden() }))
        } else {
            let scrolls = d.place == .scrollView || d.place == .buttonsInBottomBar
            let plans = Group { if !stand.parts.isEmpty { AnyView(d.control.makeBody(configuration: options(d))) } }.environment(\.isSplit, d.place == .buttonsInBottomBar)
            let more = ForEach(stand.groups.indices, id: \.self) { i in Button { sheet = i } label: { HStack { stand.groups[i].label; Spacer(minLength: 0); Image(systemName: "chevron.forward").foregroundStyle(.secondary).accessibilityHidden(true) } } }
            VStack(spacing: 16) {
                ScrollView {
                    VStack(spacing: 16) {
                        (words ?? AnyView(AutomaticSubscriptionStoreMarketingContent(name: name))).frame(maxWidth: .infinity)
                            .backgroundPreferenceValue(_ContainerBackgrounds.self) { all in ZStack { ForEach(all.indices, id: \.self) { i in if all[i].at == .subscriptionStoreHeader { all[i].view.ignoresSafeArea() } } } }
                        names
                        if scrolls { plans; more }
                    }.padding(.horizontal)
                }
                VStack(spacing: 16) {
                    if !scrolls { plans; more }
                    ForEach(bar.indices, id: \.self) { bar[$0] }
                    Extras()
                }.padding().frame(maxWidth: .infinity).background { if let g = d.ground { Rectangle().fill(g).ignoresSafeArea() } }
            }
            .environment(\.dress, d)
            .onPreferenceChange(Count.self) { _ in }
            .overlayPreferenceValue(BarKey.self) { now in Color.clear.onChange(of: now.count, initial: true) { bar = now } }
            .sheet(isPresented: Binding { sheet != nil } set: { if !$0 { sheet = nil } }) { if let sheet { page(sheet, nil) } }
        }
    }
    private struct Count: PreferenceKey { static var defaultValue: Int { 0 }; static func reduce(value: inout Int, nextValue: () -> Int) {} }
}
/// The buttons that a shop has besides: what was bought before, a code, who somebody is, and what the law wants
struct Extras: View {
    @Environment(\.dress) private var dress
    var body: some View {
        if dress.buttons[.restorePurchases] == .visible { Button(String(system: "Restore Purchases")) { Task { try? await AppStore.sync() } } }
        if dress.buttons[.redeemCode] == .visible { Button(String(system: "Redeem Code")) { unready("the sheet that takes a code") } }
        if let signsIn = dress.signsIn, dress.buttons[.signIn] != .hidden { Button(String(system: "Already subscribed? Sign In")) { signsIn() } }
        if dress.buttons[.policies] == .visible || !dress.policies.isEmpty && dress.buttons[.policies] != .hidden {
            HStack(spacing: 4) { Policy(kind: .termsOfService, name: String(system: "Terms of Service")); Text(verbatim: String(system: "and")).foregroundStyle(dress.policyInk2 ?? dress.policyInk ?? AnyShapeStyle(.secondary)); Policy(kind: .privacyPolicy, name: String(system: "Privacy Policy")) }.font(.footnote).foregroundStyle(dress.policyInk ?? AnyShapeStyle(.secondary))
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
extension Product { public struct SubscriptionRelationship: OptionSet, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let current = Self(rawValue: 1), upgrade = Self(rawValue: 8), downgrade = Self(rawValue: 2), crossgrade = Self(rawValue: 4), all: Self = [.current, .upgrade, .downgrade, .crossgrade] } }
public struct StoreButtonKind: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), cancellation = Self(name: "cancellation"), policies = Self(name: "policies"), redeemCode = Self(name: "redeemCode"), restorePurchases = Self(name: "restorePurchases"), signIn = Self(name: "signIn") }
/// What the button says, and on how many lines: each may be said after the other, `.multiline.displayName`.
public struct SubscriptionStoreButtonLabel: Hashable, Sendable {
    enum Words { case action, displayName, price }
    var words: Words?, lines: Int?
    private func with(_ w: Words) -> Self { Self(words: w, lines: lines) }
    public static let automatic = Self(), action = automatic.action, displayName = automatic.displayName, price = automatic.price, singleLine = automatic.singleLine, multiline = automatic.multiline
    public var action: Self { with(.action) }
    public var displayName: Self { with(.displayName) }
    public var price: Self { with(.price) }
    public var singleLine: Self { Self(words: words, lines: 1) }
    public var multiline: Self { Self(words: words, lines: 2) }
}
public struct SubscriptionStorePolicyKind: Hashable, Sendable { let name: String; public static let privacyPolicy = Self(name: "privacy"), termsOfService = Self(name: "terms") }
extension ContainerBackgroundPlacement { public static let subscriptionStore = Self(named: "subscriptionStore"), subscriptionStoreHeader = Self(named: "subscriptionStoreHeader"), subscriptionStoreFullHeight = Self(named: "subscriptionStoreFullHeight") }

// MARK: One plan that is offered

public struct SubscriptionOfferViewStyleConfiguration {
    public struct Icon: View { let own: AnyView; public var body: some View { own } }
    public let activeOffer: Product.SubscriptionOffer?, icon: Icon, subscriptionStatus: [Product.SubscriptionInfo.Status]
    public var visibleSubscription: Product?
    public let subscriptions: [Product]?
    let asked: Product.ID?, detail: (() -> Void)?, buys: @MainActor () -> Void
    public var state: Product.CollectionTaskState { subscriptions.map { all in .success(all, unavailable: all.isEmpty ? [asked].compactMap { $0 } : []) } ?? .loading }
    public var subscriptionGroupDisplayName: String { (visibleSubscription ?? subscriptions?.first)?.subscription?.groupDisplayName ?? "" }
    @MainActor public func subscribe() { buys() }
    @MainActor public func displayDetails() { detail?() }
}
@MainActor public protocol SubscriptionOfferViewStyle { associatedtype Body: View; typealias Configuration = SubscriptionOfferViewStyleConfiguration; @ViewBuilder func makeBody(configuration: Configuration) -> Body }
public struct SubscriptionOfferViewButtonKind: Hashable, Sendable { let own: Int; public static var detailLink: Self { Self(own: 0) } }
private struct Offered: View {
    let c: SubscriptionOfferViewStyleConfiguration, isSmall: Bool
    @Environment(\.offering) private var offering
    var body: some View {
        if let p = c.visibleSubscription {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    c.icon.frame(maxWidth: isSmall ? 40 : 60, maxHeight: isSmall ? 40 : 60)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: p.displayName).font(.headline)
                        Text(verbatim: c.activeOffer.map { Terms.first($0, p) } ?? Terms.pace(p)).font(.subheadline).foregroundStyle(.secondary)
                        if !isSmall, !p.description.isEmpty { Text(verbatim: p.description).font(.footnote).foregroundStyle(.secondary) }
                    }
                    Spacer(minLength: 0)
                    if isSmall { buy.buttonBorderShape(.capsule) }
                }
                if !isSmall { buy.controlSize(.large) }
                if offering.detail != nil, offering.link != .hidden { Button(String(system: "Learn More")) { c.displayDetails() }.font(.footnote) }
            }
        } else if c.subscriptions == nil { ProgressView().frame(maxWidth: .infinity) }
    }
    private var buy: some View { Button { c.subscribe() } label: { Text(verbatim: String(system: c.activeOffer?.paymentMode == .freeTrial ? "Try It Free" : "Subscribe")).frame(maxWidth: isSmall ? nil : .infinity) }.buttonStyle(.borderedProminent) }
}
public struct AutomaticSubscriptionOfferViewStyle: SubscriptionOfferViewStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Offered(c: c, isSmall: false) } }
public struct CompactSubscriptionOfferViewStyle: SubscriptionOfferViewStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { Offered(c: c, isSmall: true) } }
extension SubscriptionOfferViewStyle where Self == AutomaticSubscriptionOfferViewStyle { public nonisolated static var automatic: Self { Self() } }
extension SubscriptionOfferViewStyle where Self == CompactSubscriptionOfferViewStyle { public nonisolated static var compact: Self { Self() } }
private struct Offering { var style: any SubscriptionOfferViewStyle = AutomaticSubscriptionOfferViewStyle(), detail: (() -> Void)?, link = Visibility.automatic }
private struct OfferingKey: EnvironmentKey { nonisolated(unsafe) static let defaultValue = Offering() }
extension EnvironmentValues { fileprivate var offering: Offering { get { self[OfferingKey.self] } set { self[OfferingKey.self] = newValue } } }
public struct SubscriptionOfferView<Icon: View, PlaceholderIcon: View>: View {
    private let id: String?, given: Product?, group: String?, relation: Product.SubscriptionRelationship, icon: (ProductIconPhase) -> AnyView, waiting: AnyView
    @State private var found: [Product]?
    @State private var states: [Product.SubscriptionInfo.Status] = []
    @Environment(\.offering) private var offering
    @Environment(\.dress) private var dress
    @Environment(\.hears) private var hears
    private init(_ id: String?, _ p: Product?, _ g: String?, _ r: Product.SubscriptionRelationship, _ i: @escaping (ProductIconPhase) -> AnyView, _ w: AnyView) { (self.id, given, group, relation, icon, waiting) = (id, p, g, r, i, w) }
    /// Of a group: the nearest to what somebody has that is so to it, and for who has nothing the best
    private var plan: Product? {
        if let given { return given }
        guard let found else { return nil }
        if group == nil { return found.first }
        let all = found.sorted { $0.subscription?.groupLevel ?? 0 < $1.subscription?.groupLevel ?? 0 }
        guard let own = Shop.here.holds.last(where: { $0.group == group }), let now = all.first(where: { $0.id == own.product }), let level = now.subscription?.groupLevel else { return all.first }
        if relation.contains(.upgrade), let p = all.last(where: { $0.subscription!.groupLevel < level }) { return p }
        if relation.contains(.crossgrade), let p = all.first(where: { $0.subscription!.groupLevel == level && $0.id != now.id }) { return p }
        if relation.contains(.downgrade), let p = all.first(where: { $0.subscription!.groupLevel > level }) { return p }
        return relation.contains(.current) ? now : nil
    }
    public var body: some View {
        let p = plan, offer = p.flatMap { dress.offer(for: $0) }
        AnyView(offering.style.makeBody(configuration: .init(activeOffer: offer, icon: .init(own: p == nil ? waiting : icon(.unavailable)), subscriptionStatus: states, visibleSubscription: p, subscriptions: given.map { [$0] } ?? found, asked: id, detail: offering.detail) { if let p { Task { await buy(p, hears, dress, offer); await reads() } } }))
            .task(id: id ?? group ?? given?.id) { found = Shop.here.goods.filter { g in group.map { $0 == g.subscription?.subscriptionGroupID } ?? (g.id == id) }; await reads() }
    }
    private func reads() async { if let g = group ?? plan?.subscription?.subscriptionGroupID { states = (try? await Product.SubscriptionInfo.status(for: g)) ?? [] } }

    public nonisolated init(_ c: SubscriptionOfferViewStyleConfiguration) where Icon == SubscriptionOfferViewStyleConfiguration.Icon, PlaceholderIcon == SubscriptionOfferViewStyleConfiguration.Icon { self.init(nil, c.visibleSubscription, nil, .all, { _ in AnyView(c.icon) }, AnyView(c.icon)) }
    public nonisolated init(groupID g: String, visibleRelationship r: Product.SubscriptionRelationship, @ViewBuilder icon: () -> Icon, @ViewBuilder placeholderIcon: () -> PlaceholderIcon) { let i = AnyView(icon()); self.init(nil, nil, g, r, { _ in i }, AnyView(placeholderIcon())) }
    public nonisolated init(groupID g: String, visibleRelationship r: Product.SubscriptionRelationship, @ViewBuilder icon: () -> Icon) where PlaceholderIcon == AutomaticProductPlaceholderIcon { let i = AnyView(icon()); self.init(nil, nil, g, r, { _ in i }, AnyView(PlaceholderIcon())) }
    public nonisolated init(groupID g: String, visibleRelationship r: Product.SubscriptionRelationship) where Icon == EmptyView, PlaceholderIcon == EmptyView { self.init(nil, nil, g, r, { _ in AnyView(EmptyView()) }, AnyView(EmptyView())) }
    public nonisolated init(groupID g: String, visibleRelationship r: Product.SubscriptionRelationship, useAppIcon: Bool) where Icon == EmptyView, PlaceholderIcon == EmptyView { let i = useAppIcon ? AnyView(AppIcon()) : AnyView(EmptyView()); self.init(nil, nil, g, r, { _ in i }, i) }
    public nonisolated init(id: Product.ID, @ViewBuilder icon: @escaping (ProductIconPhase) -> Icon, @ViewBuilder placeholderIcon: () -> PlaceholderIcon) { self.init(id, nil, nil, .all, { AnyView(icon($0)) }, AnyView(placeholderIcon())) }
    public nonisolated init(id: Product.ID, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: () -> Icon, @ViewBuilder placeholderIcon: () -> PlaceholderIcon) { let i = AnyView(icon()); self.init(id, nil, nil, .all, { _ in i }, AnyView(placeholderIcon())) }
    public nonisolated init(id: Product.ID, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: () -> Icon) where PlaceholderIcon == AutomaticProductPlaceholderIcon { let i = AnyView(icon()); self.init(id, nil, nil, .all, { _ in i }, AnyView(PlaceholderIcon())) }
    public nonisolated init(id: Product.ID, prefersPromotionalIcon: Bool = false) where Icon == EmptyView, PlaceholderIcon == EmptyView { self.init(id, nil, nil, .all, { _ in AnyView(EmptyView()) }, AnyView(EmptyView())) }
    public nonisolated init(_ p: Product, @ViewBuilder icon: @escaping (ProductIconPhase) -> Icon) where PlaceholderIcon == EmptyView { self.init(nil, p, nil, .all, { AnyView(icon($0)) }, AnyView(EmptyView())) }
    public nonisolated init(_ p: Product, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: () -> Icon) where PlaceholderIcon == EmptyView { let i = AnyView(icon()); self.init(nil, p, nil, .all, { _ in i }, AnyView(EmptyView())) }
    public nonisolated init(_ p: Product, prefersPromotionalIcon: Bool = true) where Icon == EmptyView, PlaceholderIcon == EmptyView { self.init(nil, p, nil, .all, { _ in AnyView(EmptyView()) }, AnyView(EmptyView())) }
}
private struct AppIcon: View { var body: some View { if let i = UIImage(named: "AppIcon") { Image(uiImage: i).resizable().scaledToFit().clipShape(.rect(cornerRadius: 13, style: .continuous)) } } }
public struct AutomaticProductPlaceholderIcon: View { public var body: some View { RoundedRectangle(cornerRadius: 13, style: .continuous).fill(.quaternary) } }

// MARK: What a view says of the plans in it

extension View {
    nonisolated func said(_ f: @escaping (inout Dress) -> Void) -> some View { transformEnvironment(\.dress, transform: f) }
    public nonisolated func subscriptionStoreControlStyle(_ s: some SubscriptionStoreControlStyle) -> some View { said { ($0.control, $0.place) = (s, .automatic) } }
    public nonisolated func subscriptionStoreControlStyle<S: SubscriptionStoreControlStyle>(_ s: S, placement p: S.Placement) -> some View { said { ($0.control, $0.place) = (s, p.rawValue) } }
    public nonisolated func subscriptionStoreOptionGroupStyle(_ s: some SubscriptionOptionGroupStyle) -> some View { said { $0.groups = s } }
    public nonisolated func subscriptionStoreControlIcon(@ViewBuilder icon f: @escaping (Product, Product.SubscriptionInfo) -> some View) -> some View { said { $0.icon = { AnyView(f($0, $1)) } } }
    public nonisolated func subscriptionStoreButtonLabel(_ l: SubscriptionStoreButtonLabel) -> some View { said { $0.label = l } }
    public nonisolated func subscriptionStorePickerItemBackground(_ s: some ShapeStyle) -> some View { said { $0.item = AnyShapeStyle(s) } }
    public nonisolated func subscriptionStorePickerItemBackground(_ s: some ShapeStyle, in f: some Shape) -> some View { said { ($0.item, $0.shape) = (AnyShapeStyle(s), AnyShape(f)) } }
    public nonisolated func subscriptionStoreControlBackground(_ s: some ShapeStyle) -> some View { said { $0.ground = AnyShapeStyle(s) } }
    public nonisolated func subscriptionStoreControlBackground(_ b: SubscriptionStoreControlBackground) -> some View { said { $0.ground = b.ink } }
    public nonisolated func storeButton(_ v: Visibility, for k: StoreButtonKind...) -> some View { said { for one in k { $0.buttons[one] = v } } }
    public nonisolated func subscriptionStorePolicyDestination(url: URL, for k: SubscriptionStorePolicyKind) -> some View { said { $0.policies[k] = .url(url) } }
    public nonisolated func subscriptionStorePolicyDestination(for k: SubscriptionStorePolicyKind, @ViewBuilder destination: () -> some View) -> some View { let v = AnyView(destination()); return said { $0.policies[k] = .view(v) } }
    public nonisolated func subscriptionStorePolicyForegroundStyle(_ s: some ShapeStyle) -> some View { said { ($0.policyInk, $0.policyInk2) = (AnyShapeStyle(s), nil) } }
    public nonisolated func subscriptionStorePolicyForegroundStyle(_ a: some ShapeStyle, _ b: some ShapeStyle) -> some View { said { ($0.policyInk, $0.policyInk2) = (AnyShapeStyle(a), AnyShapeStyle(b)) } }
    public nonisolated func subscriptionStoreSignInAction(_ f: (() -> Void)?) -> some View { said { $0.signsIn = f } }
    public nonisolated func productDescription(_ v: Visibility) -> some View { said { $0.describes = v } }
    public nonisolated func productIconBorder() -> some View { said { $0.borders = true } }
    /// Which of the offers that somebody may have
    public nonisolated func preferredSubscriptionOffer(_ f: @escaping (Product, Product.SubscriptionInfo, [Product.SubscriptionOffer]) -> Product.SubscriptionOffer?) -> some View { said { $0.offer = f } }
    public nonisolated func preferredSubscriptionPricingTerms(_ f: @escaping (Product, SubscriptionInfo) -> SubscriptionInfo.PricingTerms?) -> some View { said { $0.terms = f } }
    public nonisolated func subscriptionPromotionalOffer(offer f: @escaping (Product, Product.SubscriptionInfo) -> Product.SubscriptionOffer?, signature: @escaping (Product, Product.SubscriptionInfo, Product.SubscriptionOffer) async throws -> Product.SubscriptionOffer.Signature) -> some View {
        said { ($0.offer, $0.signs) = ({ p, s, all in f(p, s) ?? all.first { $0.type != .promotional } }, { p, s, o in [.promotionalOffer(offerID: o.id ?? "", signature: try await signature(p, s, o))] }) }
    }
    public nonisolated func subscriptionPromotionalOffer(offer f: @escaping (Product, Product.SubscriptionInfo) -> Product.SubscriptionOffer?, compactJWS: @escaping (Product, Product.SubscriptionInfo, Product.SubscriptionOffer) async throws -> String) -> some View {
        said { ($0.offer, $0.signs) = ({ p, s, all in f(p, s) ?? all.first { $0.type != .promotional } }, { p, s, o in Set(Product.PurchaseOption.promotionalOffer(o.id ?? "", compactJWS: try await compactJWS(p, s, o))) }) }
    }
    public nonisolated func subscriptionIntroductoryOffer(applyOffer: @escaping (Product, Product.SubscriptionInfo) -> Bool, compactJWS: @escaping (Product, Product.SubscriptionInfo) async throws -> String) -> some View { said { ($0.begins, $0.beginsSigned) = (applyOffer, compactJWS) } }
    public nonisolated func subscriptionOfferViewStyle(_ s: some SubscriptionOfferViewStyle) -> some View { transformEnvironment(\.offering) { $0.style = s } }
    public nonisolated func subscriptionOfferViewDetailAction(_ f: (() -> Void)?) -> some View { transformEnvironment(\.offering) { $0.detail = f } }
    public nonisolated func subscriptionOfferViewButtonVisibility(_ v: Visibility, for k: SubscriptionOfferViewButtonKind...) -> some View { transformEnvironment(\.offering) { if k.contains(.detailLink) { $0.link = v } } }
}
