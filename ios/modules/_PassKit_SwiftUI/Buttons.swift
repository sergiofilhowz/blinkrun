// What SwiftUI has for PassKit: the buttons of Apple Pay and Wallet

import PassKit
import SwiftUI

public struct PayWithApplePayButtonLabel: Hashable, Sendable {
    let type: PKPaymentButtonType
    public static let plain = Self(type: .plain), buy = Self(type: .buy), setUp = Self(type: .setUp), inStore = Self(type: .inStore), donate = Self(type: .donate), checkout = Self(type: .checkout), book = Self(type: .book), subscribe = Self(type: .subscribe), reload = Self(type: .reload)
    public static let addMoney = Self(type: .addMoney), topUp = Self(type: .topUp), order = Self(type: .order), rent = Self(type: .rent), support = Self(type: .support), contribute = Self(type: .contribute), tip = Self(type: .tip), `continue` = Self(type: .continue)
}
public struct PayWithApplePayButtonStyle: Hashable, Sendable { let own: PKPaymentButtonStyle; public static let automatic = Self(own: .automatic), black = Self(own: .black), white = Self(own: .white), whiteOutline = Self(own: .whiteOutline) }
public struct AddPassToWalletButtonStyle: Hashable, Sendable { let own: PKAddPassButtonStyle; public static let black = Self(own: .black), blackOutline = Self(own: .blackOutline) }
public enum PayWithApplePayButtonPaymentAuthorizationPhase { case willAuthorize, didAuthorize(payment: PKPayment, resultHandler: (PKPaymentAuthorizationResult) -> Void), didFinish }

private struct PayKey: EnvironmentKey { static let defaultValue = PayWithApplePayButtonStyle.automatic }
private struct AddKey: EnvironmentKey { static let defaultValue = AddPassToWalletButtonStyle.black }
extension EnvironmentValues {
    fileprivate var payStyle: PayWithApplePayButtonStyle { get { self[PayKey.self] } set { self[PayKey.self] = newValue } }
    fileprivate var addStyle: AddPassToWalletButtonStyle { get { self[AddKey.self] } set { self[AddKey.self] = newValue } }
}
extension View {
    public nonisolated func payWithApplePayButtonStyle(_ s: PayWithApplePayButtonStyle) -> some View { environment(\.payStyle, s) }
    public nonisolated func addPassToWalletButtonStyle(_ s: AddPassToWalletButtonStyle) -> some View { environment(\.addStyle, s) }
}
private struct Held<B: UIButton>: UIViewRepresentable {
    let least: CGSize, make: @MainActor () -> B, does: () -> Void
    final class Ear { var does: () -> Void = {} }
    func makeCoordinator() -> Ear { Ear() }
    func makeUIView(context: Context) -> B { let b = make(), ear = context.coordinator; b.addAction(UIAction { _ in ear.does() }, for: .touchUpInside); return b }
    func updateUIView(_ v: B, context: Context) { context.coordinator.does = does }
    /// As wide as it may be, and no smaller than Apple allows
    func sizeThatFits(_ p: ProposedViewSize, uiView: B, context: Context) -> CGSize? { CGSize(width: max(least.width, p.width ?? least.width), height: max(least.height, p.height ?? least.height)) }
}
public struct PayWithApplePayButton<Fallback: View>: View {
    private let label: PayWithApplePayButtonLabel, does: () -> Void
    @Environment(\.payStyle) private var style
    /// A phone can always pay, so what an app shows instead is never seen.
    public init(_ l: PayWithApplePayButtonLabel = .plain, action: @escaping () -> Void, @ViewBuilder fallback: () -> Fallback) { (label, does) = (l, action) }
    public init(_ l: PayWithApplePayButtonLabel = .plain, action: @escaping () -> Void) where Fallback == EmptyView { (label, does) = (l, action) }
    public init(_ l: PayWithApplePayButtonLabel = .plain, request r: PKPaymentRequest, onPaymentAuthorizationChange f: @escaping (PayWithApplePayButtonPaymentAuthorizationPhase) -> Void, onMerchantSessionRequested m: (() async -> PKPaymentRequestMerchantSessionUpdate)? = nil, @ViewBuilder fallback: () -> Fallback) { (label, does) = (l, { PKPaymentAuthorizationController(paymentRequest: r).present() }) }
    public init(_ l: PayWithApplePayButtonLabel = .plain, request r: PKPaymentRequest, onPaymentAuthorizationChange f: @escaping (PayWithApplePayButtonPaymentAuthorizationPhase) -> Void, onMerchantSessionRequested m: (() async -> PKPaymentRequestMerchantSessionUpdate)? = nil) where Fallback == EmptyView { (label, does) = (l, { PKPaymentAuthorizationController(paymentRequest: r).present() }) }
    public var body: some View {
        let (type, style) = (label.type, style.own)
        Held(least: CGSize(width: type == .plain ? 100 : 140, height: 30), make: { let b = PKPaymentButton(paymentButtonType: type, paymentButtonStyle: style); b.cornerRadius = 12; b.layer.cornerCurve = .continuous; return b }, does: does).id([type.rawValue, style.rawValue])
    }
}
public struct AddPassToWalletButton<Fallback: View>: View {
    private let does: () -> Void
    @Environment(\.addStyle) private var style
    public init(action: @escaping () -> Void, @ViewBuilder fallback: () -> Fallback) { does = action }
    public init(action: @escaping () -> Void) where Fallback == EmptyView { does = action }
    public init(_ p: [PKPass], onCompletion f: @escaping (Bool) -> Void, @ViewBuilder fallback: () -> Fallback) { does = { PKPassLibrary().addPasses(p) { f($0 == .didAddPasses) } } }
    public init(_ p: [PKPass], onCompletion f: @escaping (Bool) -> Void) where Fallback == EmptyView { does = { PKPassLibrary().addPasses(p) { f($0 == .didAddPasses) } } }
    public var body: some View { let style = style.own; Held(least: CGSize(width: 122, height: 40), make: { PKAddPassButton(addPassButtonStyle: style) }, does: does).id(style) }
}
