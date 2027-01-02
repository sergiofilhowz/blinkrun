@_exported import Foundation
import Observation

// What an app extension is, and an app that has a place for some. Only the app runs here, so a place stays empty; what goes over XPC is missing.

@MainActor @preconcurrency public protocol AppExtensionConfiguration: Sendable {}
public protocol AppExtension {
    associatedtype Configuration: AppExtensionConfiguration
    @MainActor @preconcurrency init()
    @MainActor @preconcurrency var configuration: Configuration { get }
    @MainActor var extensionPoint: AppExtensionPoint { get }
    @MainActor @preconcurrency static func main() throws
}
extension AppExtension {
    public typealias Bind = AppExtensionPoint.Bind
    public typealias Identifier = AppExtensionPoint.Identifier
    public typealias Implementing = AppExtensionPoint.Capabilities
    @MainActor public var extensionPoint: AppExtensionPoint { unready("an extension that doesn't say where it belongs") }
    @MainActor @preconcurrency public static func main() throws { unready("an app extension by itself: only the app runs") }
}

public struct AppExtensionIdentity: Hashable, Identifiable, Sendable {
    public let bundleIdentifier: String, extensionPointIdentifier: String, localizedName: String
    public var id: String { bundleIdentifier }
}
public struct AppExtensionPoint: Hashable, Sendable {
    let name: String
    public init(identifier: StaticString) throws { name = "\(identifier)" }
    fileprivate init(_ n: String) { name = n }
    public protocol Attribute: Sendable {}
    public protocol Capability: Sendable {}
    public struct Name: Hashable, Sendable { let own: String; public init(_ s: StaticString) { own = "\(s)" } }
    public struct Identifier: Hashable, Sendable { let own: String; public init(_ s: StaticString) { own = "\(s)" }; public init(host: StaticString, name: StaticString) { own = "\(host).\(name)" } }
    public struct UserInterface: Attribute { public let value: Bool; public init(_ value: Bool = true) { self.value = value } }
    public struct EnhancedSecurity: Attribute { public let value: Bool; public init(_ value: Bool = true) { self.value = value } }
    public struct Scope: Attribute { public enum Restriction: Sendable { case none, application }; public init(restriction: Restriction = .application) {} }
    public enum Error: Swift.Error, Hashable, Sendable { case hostMustBeApplicationOrAppExtension, hostMustDefineAppExtensionPoint(String), hostMustHaveBundleIdentifier, invalidAppExtensionPoint, unspecifiedAppExtensionPointName }
    /// A place that an app has for the extensions of others, by the name that the app gives it
    @resultBuilder public struct Definition {
        public static func buildBlock<each T: Attribute>(_ name: Name, _ attributes: repeat each T) -> AppExtensionPoint { AppExtensionPoint((Bundle.main.bundleIdentifier ?? "") + "." + name.own) }
    }
    @resultBuilder public struct Bind {
        public static func buildBlock(_ i: Identifier) -> AppExtensionPoint { AppExtensionPoint(i.own) }
        public static func buildBlock(_ i: Identifier, _ c: Capabilities) -> AppExtensionPoint { AppExtensionPoint(i.own) }
    }
    public struct Capabilities: Capability {
        init() {}
        public init(@Builder _ f: () -> Capabilities) { self = f() }
        @resultBuilder public struct Builder {
            public static func buildBlock<each T: Capability>(_ c: repeat each T) -> Capabilities { Capabilities() }
            public static func buildLimitedAvailability(_ c: Capabilities) -> Capabilities { c }
            public static func buildOptional(_ c: Capabilities?) -> some Capability { c ?? Capabilities() }
        }
    }
    /// Who would come to the places that are watched. No other app is on this phone.
    @Observable public final class Monitor: @unchecked Sendable {
        public struct State: Hashable, Sendable { public let identities: [AppExtensionIdentity], disabledCount: Int, unapprovedCount: Int }
        @ObservationIgnored private var watched: Set<AppExtensionPoint> = []
        public init() {}
        public convenience init(appExtensionPoint p: AppExtensionPoint) async throws { self.init(); try await addAppExtensionPoint(p) }
        public func addAppExtensionPoint(_ p: AppExtensionPoint) async throws { watched.insert(p) }
        public func removeAppExtensionPoint(_ p: AppExtensionPoint) async throws { watched.remove(p) }
        public var identities: [AppExtensionIdentity] { [] }
        public var state: State { State(identities: [], disabledCount: 0, unapprovedCount: 0) }
    }
}
public struct AppExtensionProcess: Sendable {
    public struct Configuration: Sendable {
        public var appExtensionIdentity: AppExtensionIdentity, onInterruption: @Sendable () -> Void
        public init(appExtensionIdentity: AppExtensionIdentity, onInterruption: @escaping @Sendable () -> Void = {}) { (self.appExtensionIdentity, self.onInterruption) = (appExtensionIdentity, onInterruption) }
    }
    public init(configuration: Configuration) async throws { unready("another app's extension") }
    public func invalidate() {}
}
