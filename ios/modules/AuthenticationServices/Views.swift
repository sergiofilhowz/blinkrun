@_spi(Modules) import Foundation
import SwiftUI
import UIKit

// The button that signs in with Apple: black, white, or white with a line. Its words and sizes follow the rules Apple wrote down for it.

@MainActor @preconcurrency open class ASAuthorizationAppleIDButton: UIControl {
    @_foreign public nonisolated enum ButtonType: Int, Sendable { case signIn, `continue`, signUp; public static var `default`: Self { .signIn } }
    @_foreign public nonisolated enum Style: Int, Sendable { case white, whiteOutline, black }
    private let type: ButtonType, style: Style
    private let words = UILabel()
    public convenience init() { self.init(type: .default, style: .black) }
    public init(type: ButtonType, style: Style) {
        (self.type, self.style) = (type, style)
        super.init(frame: CGRect(x: 0, y: 0, width: 140, height: 30))
        backgroundColor = style == .black ? .black : .white
        if style == .whiteOutline { layer.borderWidth = 1; layer.borderColor = UIColor.black.cgColor }
        layer.cornerRadius = cornerRadius; clipsToBounds = true
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = says
        addSubview(words)
    }
    public convenience init(authorizationButtonType t: ButtonType, authorizationButtonStyle s: Style) { self.init(type: t, style: s) }
    public required init?(coder: NSCoder) { unready("a button to sign in with Apple out of a nib") }
    private var says: String { switch type { case .signIn: String(system: "Sign in with Apple"); case .continue: String(system: "Continue with Apple"); case .signUp: String(system: "Sign up with Apple") } }
    open var cornerRadius: CGFloat = 6 { didSet { layer.cornerRadius = cornerRadius } }
    open override var intrinsicContentSize: CGSize { CGSize(width: 140, height: 30) }
    open override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.6 : 1 } }
    open override func layoutSubviews() {
        super.layoutSubviews()
        // The words are 43 % as high as the button, and 19 points at most.
        let font = UIFont.systemFont(ofSize: min(19, max(12, bounds.height * 0.43)), weight: .medium), ink: UIColor = style == .black ? .white : .black
        let all = NSMutableAttributedString()
        if let logo = UIImage(systemName: "apple.logo", withConfiguration: UIImage.SymbolConfiguration(font: font))?.withTintColor(ink) { all.append(NSAttributedString(attachment: NSTextAttachment(image: logo))); all.append(NSAttributedString(string: " ")) }
        all.append(NSAttributedString(string: says, attributes: [.font: font, .foregroundColor: ink]))
        words.attributedText = all
        words.adjustsFontSizeToFitWidth = true
        let s = words.sizeThatFits(bounds.size)
        words.frame = CGRect(x: max(8, (bounds.width - s.width) / 2), y: (bounds.height - s.height) / 2, width: min(s.width, bounds.width - 16), height: s.height)
    }
}
public struct SignInWithAppleButton: View {
    public struct Label: Hashable, Sendable { let type: Int; public static let signIn = Self(type: 0), `continue` = Self(type: 1), signUp = Self(type: 2) }
    public struct Style: Hashable, Sendable { let own: Int; public static let black = Self(own: 2), white = Self(own: 0), whiteOutline = Self(own: 1) }
    private let label: Label, ask: (ASAuthorizationAppleIDRequest) -> Void, end: (Result<ASAuthorization, any Error>) -> Void
    public init(_ l: Label = .signIn, onRequest: @escaping (ASAuthorizationAppleIDRequest) -> Void, onCompletion: @escaping (Result<ASAuthorization, any Error>) -> Void) { (label, ask, end) = (l, onRequest, onCompletion) }
    @Environment(\.signInStyle) private var style
    public var body: some View { Held(type: label.type, style: style.own, ask: ask, end: end).id([label.type, style.own]) }
}
private struct StyleKey: EnvironmentKey { static let defaultValue = SignInWithAppleButton.Style.black }
extension EnvironmentValues { fileprivate var signInStyle: SignInWithAppleButton.Style { get { self[StyleKey.self] } set { self[StyleKey.self] = newValue } } }
extension View { public nonisolated func signInWithAppleButtonStyle(_ s: SignInWithAppleButton.Style) -> some View { environment(\.signInStyle, s) } }
private struct Held: UIViewRepresentable {
    let type: Int, style: Int, ask: (ASAuthorizationAppleIDRequest) -> Void, end: (Result<ASAuthorization, any Error>) -> Void
    final class Ear: NSObject, ASAuthorizationControllerDelegate {
        var owner: Held?, going: ASAuthorizationController?
        func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization a: ASAuthorization) { going = nil; owner?.end(.success(a)) }
        func authorizationController(controller: ASAuthorizationController, didCompleteWithError e: any Error) { going = nil; owner?.end(.failure(e)) }
        @MainActor func tapped() { guard let owner else { return }; let r = ASAuthorizationAppleIDProvider().createRequest(); owner.ask(r); let c = ASAuthorizationController(authorizationRequests: [r]); going = c; c.delegate = self; c.performRequests() }
    }
    func makeCoordinator() -> Ear { Ear() }
    func makeUIView(context: Context) -> ASAuthorizationAppleIDButton { let b = ASAuthorizationAppleIDButton(type: .init(rawValue: type)!, style: .init(rawValue: style)!), ear = context.coordinator; b.addAction(UIAction { _ in ear.tapped() }, for: .touchUpInside); return b }
    func updateUIView(_ v: ASAuthorizationAppleIDButton, context: Context) { context.coordinator.owner = self }
    /// As wide as it may be, and no lower than 30 points.
    func sizeThatFits(_ p: ProposedViewSize, uiView: ASAuthorizationAppleIDButton, context: Context) -> CGSize? { CGSize(width: max(140, p.width ?? 140), height: max(30, p.height ?? 30)) }
}
public enum ASAuthorizationResult: Sendable { case password(ASPasswordCredential), appleID(ASAuthorizationAppleIDCredential), passkeyAssertion(ASAuthorizationPlatformPublicKeyCredentialAssertion), passkeyRegistration(ASAuthorizationPlatformPublicKeyCredentialRegistration), securityKeyAssertion(ASAuthorizationSecurityKeyPublicKeyCredentialAssertion), securityKeyRegistration(ASAuthorizationSecurityKeyPublicKeyCredentialRegistration), passkeyAccountCreation(ASAuthorizationAccountCreationPlatformPublicKeyCredential), customMethod(ASAuthorizationCustomMethod) }

/// What `@Environment(\.authorizationController)` gives.
public struct AuthorizationController: Sendable {
    private final class Ear: NSObject, ASAuthorizationControllerDelegate, @unchecked Sendable {
        let c: CheckedContinuation<ASAuthorization, any Error>
        init(_ c: CheckedContinuation<ASAuthorization, any Error>) { self.c = c }
        func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization a: ASAuthorization) { c.resume(returning: a) }
        func authorizationController(controller: ASAuthorizationController, didCompleteWithError e: any Error) { c.resume(throwing: e) }
    }
    @MainActor private func ask(_ r: [ASAuthorizationRequest], _ how: (ASAuthorizationController) -> Void) async throws -> ASAuthorizationResult {
        var held: (ASAuthorizationController, Ear)?
        let a = try await withCheckedThrowingContinuation { (c: CheckedContinuation<ASAuthorization, any Error>) in let ear = Ear(c), one = ASAuthorizationController(authorizationRequests: r); one.delegate = ear; held = (one, ear); how(one) }
        held = nil
        switch a.credential {
        case let c as ASAuthorizationAppleIDCredential: return .appleID(c)
        case let c as ASPasswordCredential: return .password(c)
        case let c as ASAuthorizationPlatformPublicKeyCredentialAssertion: return .passkeyAssertion(c)
        case let c as ASAuthorizationPlatformPublicKeyCredentialRegistration: return .passkeyRegistration(c)
        case let c as ASAuthorizationSecurityKeyPublicKeyCredentialAssertion: return .securityKeyAssertion(c)
        case let c as ASAuthorizationSecurityKeyPublicKeyCredentialRegistration: return .securityKeyRegistration(c)
        case let c as ASAuthorizationAccountCreationPlatformPublicKeyCredential: return .passkeyAccountCreation(c)
        default: throw ASAuthorizationError(.unknown)
        }
    }
    @MainActor public func performRequest(_ r: ASAuthorizationRequest, options: ASAuthorizationController.RequestOptions = []) async throws -> ASAuthorizationResult { try await performRequests([r], options: options) }
    @MainActor public func performRequests(_ r: [ASAuthorizationRequest], options o: ASAuthorizationController.RequestOptions = []) async throws -> ASAuthorizationResult { try await ask(r) { $0.performRequests(options: o) } }
    @MainActor public func performRequest(_ r: ASAuthorizationRequest, customMethods: [ASAuthorizationCustomMethod]) async throws -> ASAuthorizationResult { try await performRequests([r], customMethods: customMethods) }
    @MainActor public func performRequests(_ r: [ASAuthorizationRequest], customMethods m: [ASAuthorizationCustomMethod]) async throws -> ASAuthorizationResult { try await ask(r) { $0.customAuthorizationMethods = m; $0.performRequests() } }
    @MainActor public func performAutoFillAssistedRequest(_ r: ASAuthorizationRequest) async throws -> ASAuthorizationResult { try await performAutoFillAssistedRequests([r]) }
    @MainActor public func performAutoFillAssistedRequests(_ r: [ASAuthorizationRequest]) async throws -> ASAuthorizationResult { try await ask(r) { $0.performAutoFillAssistedRequests() } }
}
public struct WebAuthenticationSession: Sendable {
    public enum BrowserSession: Sendable { case ephemeral, shared }
    private final class Anchor: NSObject, ASWebAuthenticationPresentationContextProviding {
        func presentationAnchor(for: ASWebAuthenticationSession) -> ASPresentationAnchor { UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first ?? ASPresentationAnchor() }
        var session: ASWebAuthenticationSession?
    }
    @MainActor private func signs(_ url: URL, _ c: ASWebAuthenticationSession.Callback, _ how: BrowserSession?, _ fields: [String: String]?) async throws -> URL {
        let anchor = Anchor()
        defer { anchor.session = nil }
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (k: CheckedContinuation<URL, any Error>) in
                let s = ASWebAuthenticationSession(url: url, callback: c) { u, e in if let u { k.resume(returning: u) } else { k.resume(throwing: e ?? ASWebAuthenticationSessionError(.canceledLogin)) } }
                s.presentationContextProvider = anchor
                s.prefersEphemeralWebBrowserSession = how == .ephemeral
                s.additionalHeaderFields = fields
                anchor.session = s
                if !s.start() { k.resume(throwing: ASWebAuthenticationSessionError(.presentationContextInvalid)) }
            }
        } onCancel: { DispatchQueue.main.async { anchor.session?.cancel() } }
    }
    @MainActor public func authenticate(using url: URL, callbackURLScheme: String, preferredBrowserSession: BrowserSession? = nil) async throws -> URL { try await signs(url, .customScheme(callbackURLScheme), preferredBrowserSession, nil) }
    @MainActor public func authenticate(using url: URL, callback: ASWebAuthenticationSession.Callback, preferredBrowserSession: BrowserSession? = nil, additionalHeaderFields: [String: String]) async throws -> URL { try await signs(url, callback, preferredBrowserSession, additionalHeaderFields) }
}
extension EnvironmentValues { public var authorizationController: AuthorizationController { AuthorizationController() }; public var webAuthenticationSession: WebAuthenticationSession { WebAuthenticationSession() } }
